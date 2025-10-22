require 'yt_dlp'

class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")

    video = YtDlp::Video.new(clip.original_url)
    video.download(path: "tmp/downloads")

    clip.update(title: video.title, status: "downloaded")
  rescue => e
    clip.update(status: "failed")
    Rails.logger.error "Failed to process clip #{clip.id}: #{e.message}"
  end
end
