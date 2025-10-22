require 'yt_dlp'
require 'terrapin'

class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    video = YtDlp::Video.new(clip.original_url)
    downloaded_file_path = video.download(path: "tmp/downloads")

    clip.update(title: video.title, status: "downloaded")

    if clip.start_time.present? && clip.end_time.present?
      # Trim the video
      input_path = downloaded_file_path
      extension = File.extname(input_path)
      output_path = "tmp/downloads/clip-#{clip.id}#{extension}"

      ffmpeg = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -ss :start_time -to :end_time -c copy :output_path")
      ffmpeg.run(input_path: input_path, start_time: clip.start_time, end_time: clip.end_time, output_path: output_path)

      clip.update(status: "trimmed")
    end
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
