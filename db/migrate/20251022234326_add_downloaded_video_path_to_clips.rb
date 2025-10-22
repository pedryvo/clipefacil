class AddDownloadedVideoPathToClips < ActiveRecord::Migration[8.1]
  def change
    add_column :clips, :downloaded_video_path, :string
  end
end
