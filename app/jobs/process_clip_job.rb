require 'yt_dlp'
require 'terrapin'
require 'whispercpp'

class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    # Download video
    video = YtDlp::Video.new(clip.original_url)
    downloaded_file_path = video.download(path: "tmp/downloads")
    clip.update(title: video.title, status: "downloaded")

    # Extract audio
    audio_path = "tmp/downloads/audio-#{clip.id}.wav"
    ffmpeg_audio = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -vn -ar 16000 -ac 1 -c:a pcm_s16le :output_path")
    ffmpeg_audio.run(input_path: downloaded_file_path, output_path: audio_path)

    # Transcribe audio
    model_path = "vendor/models/ggml-base.bin"
    whisper = WhisperCpp::Whisper.new(model_path)
    result = whisper.transcribe(audio_path, language: 'pt', print_timestamps: true)

    # Save transcript
    transcript_path = "tmp/downloads/transcript-#{clip.id}.txt"
    File.open(transcript_path, "w") do |file|
      file.puts result
    end

    clip.update(status: "transcribed")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
