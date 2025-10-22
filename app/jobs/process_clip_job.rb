require "google/cloud/speech"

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
    ffmpeg_audio = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -vn -acodec pcm_s16le -ar 44100 -ac 1 :output_path")
    ffmpeg_audio.run(input_path: downloaded_file_path, output_path: audio_path)

    # Transcribe audio
    speech = Google::Cloud::Speech.speech
    config = { language_code: "en-US", enable_word_time_offsets: true }
    audio = { uri: "gs://your-bucket-name/" + File.basename(audio_path) } # This needs to be a GCS URI

    # The above line is a placeholder. For now, we will read the file directly.
    audio_file = File.binread(audio_path)
    audio = { content: audio_file }

    operation = speech.long_running_recognize(config: config, audio: audio)
    operation.wait_until_done!
    results = operation.response.results

    # Save transcript
    transcript_path = "tmp/downloads/transcript-#{clip.id}.txt"
    File.open(transcript_path, "w") do |file|
      results.each do |result|
        result.alternatives.each do |alternative|
          alternative.words.each do |word_info|
            start_time = word_info.start_time.seconds + word_info.start_time.nanos * 1e-9
            end_time = word_info.end_time.seconds + word_info.end_time.nanos * 1e-9
            file.puts "[#{start_time} - #{end_time}] #{word_info.word}"
          end
        end
      end
    end

    clip.update(status: "transcribed")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
