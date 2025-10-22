# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2025_10_22_234326) do
  create_table "clips", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "downloaded_video_path"
    t.string "end_time"
    t.string "original_url"
    t.integer "parent_clip_id"
    t.string "start_time"
    t.string "status"
    t.string "title"
    t.datetime "updated_at", null: false
    t.index ["parent_clip_id"], name: "index_clips_on_parent_clip_id"
  end

  add_foreign_key "clips", "clips", column: "parent_clip_id"
end
