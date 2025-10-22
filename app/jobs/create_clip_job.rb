require 'terrapin'

class CreateClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    parent_clip = clip.parent_clip
    input_path = parent_clip.downloaded_video_path
    extension = File.extname(input_path)
    output_path = "tmp/downloads/clip-#{clip.id}#{extension}"

    ffmpeg = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -ss :start_time -to :end_time -c copy :output_path")
    ffmpeg.run(input_path: input_path, start_time: clip.start_time, end_time: clip.end_time, output_path: output_path)

    clip.update(status: "completed")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to create clip #{clip.id}: #{e.message}"
  end
end
