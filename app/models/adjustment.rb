class Adjustment < ApplicationRecord
  # Associations
  belongs_to :dispute
  belongs_to :user

  # Enums
  enum adjustment_type: { credit: 0, debit: 1 }

  # Validations
  validates :amount_cents, presence: true, numericality: { other_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[USD] }
  validates :reason, presence: true
  validates :adjustment_type, presence: true
  validates :description, length: { maximum: 1000 }

  # Scopes
  scope :recent, -> { order(created_at: :desc) }

  # Methods
  def amount_dollars
    amount_cents / 100.0
  end

  def processed?
    processed_at.present?
  end

  def pending?
    processed_at.nil?
  end

  def net_amount_cents
    credit? ? amount_cents : -amount_cents
  end

  def net_amount_dollars
    net_amount_cents / 100.0
  end
end
