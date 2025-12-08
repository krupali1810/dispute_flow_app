class ProcessDisputeWebhookJob
  include Sidekiq::Job

  sidekiq_options retry: 3, dead: false

  def perform(webhook_data, idempotency_key)
    # Handle out-of-order delivery by checking event timestamp
    occurred_at = Time.parse(webhook_data["occurred_at"])

    case webhook_data["event_type"]
    when "dispute.opened"
      handle_dispute_opened(webhook_data, idempotency_key, occurred_at)
    when "dispute.updated"
      handle_dispute_updated(webhook_data, idempotency_key, occurred_at)
    when "dispute.closed"
      handle_dispute_closed(webhook_data, idempotency_key, occurred_at)
    end
  end

  private

  def handle_dispute_opened(data, idempotency_key, occurred_at)
    # Find or create charge first
    charge = find_or_create_charge(data)

    # Check if dispute already exists (idempotency)
    dispute = Dispute.find_by(external_id: data["dispute_external_id"])

    if dispute
      # Update if this event is newer
      update_if_newer(dispute, data, occurred_at)
    else
      # Create new dispute
      dispute = create_dispute(charge, data, idempotency_key, occurred_at)
    end

    log_case_action(dispute, "dispute_opened", data)
  end

  def handle_dispute_updated(data, idempotency_key, occurred_at)
    dispute = Dispute.find_by(external_id: data["dispute_external_id"])

    unless dispute
      # Create dispute if it doesn't exist (out-of-order delivery)
      charge = find_or_create_charge(data)
      dispute = create_dispute(charge, data, idempotency_key, occurred_at)
    end

    update_if_newer(dispute, data, occurred_at)
    log_case_action(dispute, "dispute_updated", data)
  end

  def handle_dispute_closed(data, idempotency_key, occurred_at)
    dispute = Dispute.find_by(external_id: data["dispute_external_id"])

    return unless dispute

    # Only update if this close event is newer
    if dispute.last_external_update_at.nil? || occurred_at > dispute.last_external_update_at
      status = data["status"] == "won" ? "won" : "lost"

      dispute.update!(
        status: status,
        closed_at: occurred_at,
        last_external_update_at: occurred_at,
        external_payload: dispute.external_payload.merge(data)
      )
    end

    log_case_action(dispute, "dispute_closed", data)
  end

  def find_or_create_charge(data)
    Charge.find_or_create_by(external_id: data["charge_external_id"]) do |charge|
      charge.amount_cents = data["amount_cents"].to_i
      charge.currency = data["currency"] || "USD"
      charge.description = "Charge #{data["charge_external_id"]}"
    end
  end

  def create_dispute(charge, data, idempotency_key, occurred_at)
    Dispute.create!(
      charge: charge,
      external_id: data["dispute_external_id"],
      status: map_external_status(data["status"]),
      amount_cents: data["amount_cents"].to_i,
      currency: data["currency"] || "USD",
      opened_at: occurred_at,
      reason: data["reason"],
      external_payload: data,
      idempotency_key: idempotency_key,
      last_external_update_at: occurred_at
    )
  end

  def update_if_newer(dispute, data, occurred_at)
    # Only update if this event is newer than the last update
    if dispute.last_external_update_at.nil? || occurred_at > dispute.last_external_update_at
      status = map_external_status(data["status"])

      dispute.update!(
        status: status,
        last_external_update_at: occurred_at,
        external_payload: dispute.external_payload.merge(data)
      )
    end
  end

  def map_external_status(external_status)
    # Map external status to internal enum
    case external_status&.downcase
    when "open", "new", "pending"
      "open"
    when "needs_evidence", "evidence_required"
      "needs_evidence"
    when "under_review", "awaiting_decision"
      "awaiting_decision"
    when "won", "resolved_favorable"
      "won"
    when "lost", "resolved_unfavorable"
      "lost"
    else
      "open" # Default fallback
    end
  end

  def log_case_action(dispute, action, data)
    CaseAction.create!(
      dispute: dispute,
      actor: "system",
      action: action,
      details: {
        webhook_data: data,
        event_type: data["event_type"]
      }
    )
  end
end
