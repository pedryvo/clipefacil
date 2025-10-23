class Clip < ApplicationRecord
  belongs_to :parent_clip, class_name: "Clip", optional: true
  has_many :sub_clips, class_name: "Clip", foreign_key: "parent_clip_id", dependent: :destroy
  
  # Validações
  validates :original_url, presence: true
  validates :status, presence: true
  
  # Scopes úteis
  scope :main_clips, -> { where(parent_clip_id: nil) }
  scope :sub_clips, -> { where.not(parent_clip_id: nil) }
  scope :completed, -> { where(status: 'completed') }
  scope :failed, -> { where(status: 'failed') }
  scope :processing, -> { where(status: ['pending', 'processing', 'downloaded', 'transcribed']) }
end
