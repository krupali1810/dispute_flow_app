class Dispute < ApplicationRecord
  # Associations
  belongs_to :charge
  has_many :case_actions, dependent: :destroy
  has_many :evidence, dependent: :destroy
  has_many :adjustments, dependent: :destroy

  # Enums
  enum :status, { open: 0, needs_evidence: 1, awaiting_decision: 2, won: 3, lost: 4 }

  # Validations
  validates :external_id, presence: true, uniqueness: true
  validates :status, presence: true
  validates :amount_cents, presence: true, numericality: { greater_than: 0 }
  validates :currency, presence: true, inclusion: { in: %w[USD] }
  validates :opened_at, presence: true
  validates :idempotency_key, presence: true, uniqueness: true
  validates :closed_at, presence: true, if: -> { won? || lost? }

  # Scopes
  scope :active, -> { where.not(status: [ :won, :lost ]) }
  scope :recent, -> { order(opened_at: :desc) }

  # Callbacks
  after_update :log_status_change, if: :saved_change_to_status?

  # Methods
  def amount_dollars
    amount_cents / 100.0
  end

  def closed?
    won? || lost?
  end

  def duration_days
    return nil unless closed_at && opened_at
    ((closed_at - opened_at) / 1.day).round(1)
  end

  def can_transition_to?(new_status)
    valid_transitions = {
      "open" => %w[needs_evidence awaiting_decision won lost],
      "needs_evidence" => %w[awaiting_decision won lost],
      "awaiting_decision" => %w[won lost],
      "won" => %w[open], # reopening
      "lost" => %w[open] # reopening
    }
    valid_transitions[status]&.include?(new_status.to_s)
  end

  private

  def log_status_change
    CaseAction.create!(
      dispute: self,
      actor: "system",
      action: "status_changed",
      details: {
        previous_status: status_before_last_save,
        new_status: status
      }
    )
  end
end
