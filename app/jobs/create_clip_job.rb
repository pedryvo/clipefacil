require 'terrapin'
require 'open3'
require 'json'

class CreateClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    parent_clip = clip.parent_clip
    input_path = parent_clip.downloaded_video_path
    extension = File.extname(input_path)
    trimmed_output_path = "tmp/downloads/trimmed-#{clip.id}#{extension}"

    # Trim the video first
    ffmpeg_trim = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -ss :start_time -to :end_time -c copy :output_path")
    ffmpeg_trim.run(input_path: input_path, start_time: clip.start_time, end_time: clip.end_time, output_path: trimmed_output_path)

    # Detect faces
    python_executable = "/home/pedryvo/.local/share/mise/installs/python/3.14.0/bin/python"
    script_path = "/home/pedryvo/Documents/projs/clipefacil/lib/python/face_detection.py"
    stdout, stderr, status = Open3.capture3(python_executable, script_path, trimmed_output_path)

    if status.success?
      face_data = JSON.parse(stdout)

      if face_data['error']
        Rails.logger.error "Face detection failed for clip #{clip.id}: #{face_data['error']}"
      else
        # Calculate crop parameters
        video_info = Terrapin::CommandLine.new("ffprobe", "-v error -select_streams v:0 -show_entries stream=width,height -of csv=s=x:p=0 :input_path")
        video_width, video_height = video_info.run(input_path: trimmed_output_path).strip.split('x').map(&:to_i)

        face_x = face_data['x']
        face_y = face_data['y']
        face_w = face_data['w']
        face_h = face_data['h']

        target_aspect_ratio = 9.0 / 16.0
        crop_width = (video_height * target_aspect_ratio).to_i
        crop_height = video_height

        crop_x = (face_x + face_w / 2) - (crop_width / 2)
        crop_y = 0

        # Ensure crop area is within video bounds
        crop_x = [0, [crop_x, video_width - crop_width].min].max

        # Crop the video
        cropped_output_path = "tmp/downloads/cropped-#{clip.id}#{extension}"
        ffmpeg_crop = Terrapin::CommandLine.new("ffmpeg", "-i :input_path -vf crop=:w:":h:":x:":y -c:a copy :output_path")
        ffmpeg_crop.run(input_path: trimmed_output_path, w: crop_width, h: crop_height, x: crop_x, y: crop_y, output_path: cropped_output_path)

        clip.update(status: "completed", downloaded_video_path: cropped_output_path)
      end
    else
      Rails.logger.error "Face detection script failed for clip #{clip.id}: #{stderr}"
      clip.update(status: "failed")
    end
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to create clip #{clip.id}: #{e.message}"
  end
end
