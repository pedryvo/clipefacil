require 'yt_dlp'
require 'terrapin'
require 'whispercpp'

require 'rllama'

class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    # Download video
    video = YtDlp::Video.new(clip.original_url)
    downloaded_file_path = video.download(path: "tmp/downloads")
    clip.update(title: video.title, status: "downloaded", downloaded_video_path: downloaded_file_path)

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

    # Analyze transcript with LLM
    transcript = File.read(transcript_path)
    prompt = "A seguir está a transcrição de um vídeo. Identifique as 3 partes mais interessantes e que fariam bons clipes para redes sociais. Para cada parte, forneça o tempo de início e fim no formato [HH:MM:SS.MS --> HH:MM:SS.MS].\n\n#{transcript}"

    llm_model_path = "vendor/models/phi-2.Q2_K.gguf"
    llm = Rllama::Llama.new(llm_model_path)
    llm_result = llm.completion(prompt)

    Rails.logger.info \"LLM result for clip #{clip.id}: #{llm_result}\"\n\n    # Parse LLM output and create sub-clips\n    llm_result.scan(/\[(\\d{2}:\\d{2}:\\d{2}\\.\\d{3}) --> (\\d{2}:\\d{2}:\\d{2}\\.\\d{3})\]/).each do |start_time, end_time|\n      sub_clip = Clip.create!(\n        parent_clip_id: clip.id,\n        original_url: clip.original_url,\n        start_time: start_time,\n        end_time: end_time,\n        status: \"pending\"\n      )\n      CreateClipJob.perform_later(sub_clip)\n    end\n\n    clip.update(status: \"analyzed\")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
