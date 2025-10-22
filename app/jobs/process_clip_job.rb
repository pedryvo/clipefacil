class ProcessClipJob < ApplicationJob
  queue_as :default

  def perform(clip)
    clip.update(status: "processing")
    sleep 10
    clip.update(status: "completed")
  end
end
