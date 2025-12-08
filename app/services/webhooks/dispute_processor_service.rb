class Webhooks::DisputeProcessorService
  attr_reader :webhook_data, :idempotency_key, :result

  def initialize(webhook_data:, idempotency_key:)
    @webhook_data = webhook_data
    @idempotency_key = idempotency_key
    @result = { success: false, message: "", dispute: nil }
  end

  def call
    # Handle out-of-order delivery by checking event timestamp
    occurred_at = Time.parse(webhook_data["occurred_at"])

    case webhook_data["event_type"]
    when "dispute.opened"
      handle_dispute_opened(occurred_at)
    when "dispute.updated"
      handle_dispute_updated(occurred_at)
    when "dispute.closed"
      handle_dispute_closed(occurred_at)
    else
      @result[:message] = "Unknown event type: #{webhook_data['event_type']}"
      return self
    end

    @result[:success] = true
    self
  rescue StandardError => e
    @result[:message] = "Processing failed: #{e.message}"
    Rails.logger.error "Webhook processing error: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    self
  end

  private

  def handle_dispute_opened(occurred_at)
    charge = find_or_create_charge
    dispute = Dispute.find_by(external_id: webhook_data["dispute_external_id"])

    if dispute
      update_if_newer(dispute, occurred_at)
      @result[:message] = "Updated existing dispute"
    else
      dispute = create_dispute(charge, occurred_at)
      @result[:message] = "Created new dispute"
    end

    @result[:dispute] = dispute
    log_case_action(dispute, "dispute_opened")
  end

  def handle_dispute_updated(occurred_at)
    dispute = Dispute.find_by(external_id: webhook_data["dispute_external_id"])

    unless dispute
      # Create dispute if it doesn't exist (out-of-order delivery)
      charge = find_or_create_charge
      dispute = create_dispute(charge, occurred_at)
      @result[:message] = "Created dispute from update event"
    else
      update_if_newer(dispute, occurred_at)
      @result[:message] = "Updated existing dispute"
    end

    @result[:dispute] = dispute
    log_case_action(dispute, "dispute_updated")
  end

  def handle_dispute_closed(occurred_at)
    dispute = Dispute.find_by(external_id: webhook_data["dispute_external_id"])

    unless dispute
      @result[:message] = "Dispute not found for closure"
      return
    end

    # Only update if this close event is newer
    if dispute.last_external_update_at.nil? || occurred_at > dispute.last_external_update_at
      status = webhook_data["status"] == "won" ? "won" : "lost"

      dispute.update!(
        status: status,
        closed_at: occurred_at,
        last_external_update_at: occurred_at,
        external_payload: dispute.external_payload.merge(webhook_data)
      )
      @result[:message] = "Closed dispute as #{status}"
    else
      @result[:message] = "Ignored outdated close event"
    end

    @result[:dispute] = dispute
    log_case_action(dispute, "dispute_closed")
  end

  def find_or_create_charge
    Charge.find_or_create_by(external_id: webhook_data["charge_external_id"]) do |charge|
      charge.amount_cents = webhook_data["amount_cents"].to_i
      charge.currency = webhook_data["currency"] || "USD"
      charge.description = "Charge #{webhook_data["charge_external_id"]}"
    end
  end

  def create_dispute(charge, occurred_at)
    Dispute.create!(
      charge: charge,
      external_id: webhook_data["dispute_external_id"],
      status: map_external_status(webhook_data["status"]),
      amount_cents: webhook_data["amount_cents"].to_i,
      currency: webhook_data["currency"] || "USD",
      opened_at: occurred_at,
      reason: webhook_data["reason"],
      external_payload: webhook_data,
      idempotency_key: idempotency_key,
      last_external_update_at: occurred_at
    )
  end

  def update_if_newer(dispute, occurred_at)
    # Only update if this event is newer than the last update
    if dispute.last_external_update_at.nil? || occurred_at > dispute.last_external_update_at
      status = map_external_status(webhook_data["status"])

      dispute.update!(
        status: status,
        last_external_update_at: occurred_at,
        external_payload: dispute.external_payload.merge(webhook_data)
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

  def log_case_action(dispute, action)
    CaseAction.create!(
      dispute: dispute,
      actor: "system",
      action: action,
      details: {
        webhook_data: webhook_data,
        event_type: webhook_data["event_type"],
        idempotency_key: idempotency_key
      }
    )
  end
end
