class Clip < ApplicationRecord
  belongs_to :parent_clip, class_name: "Clip", optional: true
  has_many :sub_clips, class_name: "Clip", foreign_key: "parent_clip_id"
end
