class AddStartAndEndTimesToClips < ActiveRecord::Migration[8.1]
  def change
    add_column :clips, :start_time, :string
    add_column :clips, :end_time, :string
  end
end
