class CaseAction < ApplicationRecord
  # Associations
  belongs_to :dispute
  belongs_to :user, optional: true

  # Validations
  validates :actor, presence: true
  validates :action, presence: true
  validates :created_at, presence: true

  # Scopes
  scope :recent, -> { order(created_at: :desc) }

  # Callbacks
  before_validation :set_actor_from_user

  # Methods
  def system_action?
    user_id.nil?
  end

  def user_action?
    user_id.present?
  end

  private

  def set_actor_from_user
    self.actor = user&.email || "system" if actor.blank?
  end
end
