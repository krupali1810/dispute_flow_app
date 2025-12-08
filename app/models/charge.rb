class Charge < ApplicationRecord
  # Associations
  has_many :disputes, dependent: :destroy

  # Validations
  validates :external_id, presence: true, uniqueness: true
  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[USD] }
  validates :description, length: { maximum: 1000 }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }

  # Methods
  def amount_dollars
    amount_cents / 100.0
  end

  def disputed?
    disputes.exists?
  end
end
