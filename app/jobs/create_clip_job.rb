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

        clip.update(status: \"completed\", downloaded_video_path: cropped_output_path)\n\n        # Add subtitles\n        transcript_path = \"tmp/downloads/transcript-#{parent_clip.id}.txt\"\n        srt_path = generate_srt(transcript_path, clip.start_time, clip.end_time)\n        final_output_path = \"tmp/downloads/final-#{clip.id}#{extension}\"\n        ffmpeg_subtitles = Terrapin::CommandLine.new(\"ffmpeg\", \"-i :input_path -vf subtitles=:srt_path :output_path\")\n        ffmpeg_subtitles.run(input_path: cropped_output_path, srt_path: srt_path, output_path: final_output_path)\n\n        clip.update(downloaded_video_path: final_output_path)\n      end\n    else\n      Rails.logger.error \"Face detection script failed for clip #{clip.id}: #{stderr}\"\n      clip.update(status: \"failed\")\n    end\n  rescue => e\n    clip.update(status: \"failed\")\n    Rails.logger.error \"Failed to create clip #{clip.id}: #{e.message}\"\n  end\n\n  private\n\n  def generate_srt(transcript_path, start_time, end_time)\n    srt_path = \"tmp/downloads/subtitles-#{Time.now.to_i}.srt\"\n    File.open(srt_path, \"w\") do |srt_file|\n      File.foreach(transcript_path).with_index do |line, index|\n        if line.match?(/\\A\\[(\[^\\]]+)\\] (.*)/)\n          timestamp_str, text = line.match(/\\A\\[(\[^\\]]+)\\] (.*)/).captures\n          start_t, end_t = timestamp_str.split(\" --> \").map { |t| time_to_seconds(t) }\n\n          clip_start_time = time_to_seconds(start_time)\n          clip_end_time = time_to_seconds(end_time)\n\n          if start_t >= clip_start_time && end_t <= clip_end_time\n            srt_file.puts(index + 1)\n            srt_file.puts(\"#{seconds_to_srt_time(start_t - clip_start_time)} --> #{seconds_to_srt_time(end_t - clip_start_time)}\")\n            srt_file.puts(text)\n            srt_file.puts\n          end\n        end\n      end\n    end\n    srt_path\n  end\n\n  def time_to_seconds(time_str)\n    h, m, s = time_str.split(\':\').map(&:to_f)\n    h * 3600 + m * 60 + s\n  end\n\n  def seconds_to_srt_time(seconds)\n    h = (seconds / 3600).to_i\n    m = ((seconds % 3600) / 60).to_i\n    s = (seconds % 60).to_f\n    format(\"%02d:%02d:%06.3f\", h, m, s).gsub(\'.\', \',\')\n  end
end
