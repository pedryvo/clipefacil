class CreateClips < ActiveRecord::Migration[8.1]
  def change
    create_table :clips do |t|
      t.string :original_url
      t.string :status
      t.string :title

      t.timestamps
    end
  end
end
