class Evidence < ApplicationRecord
  # Associations
  belongs_to :dispute
  belongs_to :user

  # Validations
  validates :kind, presence: true, inclusion: { in: %w[note file document screenshot] }
  validates :content, presence: true, if: -> { kind == "note" }
  validates :file_name, presence: true, if: -> { kind != "note" }
  validates :description, length: { maximum: 500 }
  validate :content_or_file_present

  # Scopes
  scope :recent, -> { order(created_at: :desc) }

  # Methods
  def file?
    kind != "note"
  end

  def note?
    kind == "note"
  end

  def file_size_mb
    return nil unless file_size
    (file_size / 1024.0 / 1024.0).round(2)
  end

  private

  def content_or_file_present
    if note? && content.blank?
      errors.add(:content, "cannot be blank for notes")
    elsif file? && file_name.blank?
      errors.add(:file_name, "cannot be blank for files")
    end
  end
end
