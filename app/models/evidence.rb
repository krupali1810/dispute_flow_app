class Evidence < ApplicationRecord
  # Associations
  belongs_to :dispute
  belongs_to :user
  has_one_attached :file

  # Validations
  validates :kind, presence: true, inclusion: { in: %w[note file document screenshot] }
  validates :content, presence: true, if: -> { kind == "note" }
  validates :file_name, presence: true, if: -> { kind != "note" && !file.attached? }
  validates :description, length: { maximum: 500 }
  validate :content_or_file_present
  validate :file_size_limit
  validate :file_content_type_allowed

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
    if file.attached?
      (file.byte_size / 1024.0 / 1024.0).round(2)
    elsif file_size
      (file_size / 1024.0 / 1024.0).round(2)
    else
      nil
    end
  end

  def attached_file_name
    file.attached? ? file.filename.to_s : file_name
  end

  def attached_file_url
    file.attached? ? Rails.application.routes.url_helpers.rails_blob_path(file, only_path: true) : nil
  end

  private

  def content_or_file_present
    if note? && content.blank?
      errors.add(:content, "cannot be blank for notes")
    elsif file? && !file.attached? && file_name.blank?
      errors.add(:file, "must be attached or file name provided")
    end
  end

  def file_size_limit
    return unless file.attached?

    if file.byte_size > 10.megabytes
      errors.add(:file, "must be less than 10MB")
    end
  end

  def file_content_type_allowed
    return unless file.attached?

    allowed_types = [
      "application/pdf",
      "image/jpeg", "image/jpg", "image/png", "image/gif",
      "application/msword",
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      "text/plain"
    ]

    unless allowed_types.include?(file.content_type)
      errors.add(:file, "must be a PDF, image (JPG/PNG/GIF), Word document, or text file")
    end
  end
end
