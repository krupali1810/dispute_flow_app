class User < ApplicationRecord
  has_secure_password

  # Associations
  has_many :case_actions, dependent: :destroy
  has_many :evidence, dependent: :destroy
  has_many :adjustments, dependent: :destroy

  # Enums
  enum :role, { read_only: 0, reviewer: 1, admin: 2 }

  # Validations
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :role, presence: true
  validates :time_zone, presence: true
  validates :first_name, :last_name, length: { maximum: 100 }

  # Scopes
  scope :active, -> { where(active: true) }

  # Callbacks
  before_validation :normalize_email
  before_save :set_default_timezone

  private

  def normalize_email
    self.email = email&.downcase&.strip
  end

  def set_default_timezone
    self.time_zone ||= "UTC"
  end
end
