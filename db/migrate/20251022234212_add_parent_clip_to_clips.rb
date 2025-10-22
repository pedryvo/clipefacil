class AddParentClipToClips < ActiveRecord::Migration[8.1]
  def change
    add_reference :clips, :parent_clip, null: true, foreign_key: { to_table: :clips }
  end
end
