class Webhooks::ValidationService
  REQUIRED_FIELDS = %w[event_type external_id occurred_at].freeze
  DISPUTE_REQUIRED_FIELDS = %w[dispute_external_id charge_external_id amount_cents].freeze
  VALID_EVENT_TYPES = %w[dispute.opened dispute.updated dispute.closed].freeze
  MAX_PAYLOAD_SIZE = 1.megabyte

  attr_reader :webhook_data, :errors

  def initialize(webhook_data)
    @webhook_data = webhook_data
    @errors = []
  end

  def valid?
    @errors = []

    validate_payload_size
    validate_required_fields
    validate_event_type
    validate_dispute_fields if dispute_event?
    validate_timestamps
    validate_amounts
    validate_data_types

    @errors.empty?
  end

  private

  def validate_payload_size
    payload_size = webhook_data.to_json.bytesize
    if payload_size > MAX_PAYLOAD_SIZE
      @errors << "Payload too large: #{payload_size} bytes (max: #{MAX_PAYLOAD_SIZE})"
    end
  end

  def validate_required_fields
    REQUIRED_FIELDS.each do |field|
      if webhook_data[field].blank?
        @errors << "Missing required field: #{field}"
      end
    end
  end

  def validate_event_type
    unless VALID_EVENT_TYPES.include?(webhook_data["event_type"])
      @errors << "Invalid event_type: #{webhook_data['event_type']}"
    end
  end

  def validate_dispute_fields
    DISPUTE_REQUIRED_FIELDS.each do |field|
      if webhook_data[field].blank?
        @errors << "Missing required dispute field: #{field}"
      end
    end
  end

  def dispute_event?
    webhook_data["event_type"]&.start_with?("dispute.")
  end

  def validate_timestamps
    begin
      occurred_at = Time.parse(webhook_data["occurred_at"])

      # Reject events from the future (allowing 5 minute clock skew)
      if occurred_at > 5.minutes.from_now
        @errors << "Event timestamp is in the future: #{webhook_data['occurred_at']}"
      end

      # Reject very old events (older than 30 days)
      if occurred_at < 30.days.ago
        @errors << "Event timestamp is too old: #{webhook_data['occurred_at']}"
      end

    rescue ArgumentError => e
      @errors << "Invalid timestamp format: #{webhook_data['occurred_at']}"
    end
  end

  def validate_amounts
    if webhook_data["amount_cents"].present?
      amount = webhook_data["amount_cents"].to_i

      if amount <= 0
        @errors << "Amount must be positive: #{webhook_data['amount_cents']}"
      end

      if amount > 99_999_999_99 # $999,999.99 max
        @errors << "Amount too large: #{webhook_data['amount_cents']}"
      end
    end
  end

  def validate_data_types
    # Validate external IDs are strings and reasonable length
    if webhook_data["external_id"].present?
      external_id = webhook_data["external_id"]
      unless external_id.is_a?(String) && external_id.length <= 255
        @errors << "Invalid external_id format or length"
      end
    end

    if webhook_data["dispute_external_id"].present?
      dispute_id = webhook_data["dispute_external_id"]
      unless dispute_id.is_a?(String) && dispute_id.length <= 255
        @errors << "Invalid dispute_external_id format or length"
      end
    end

    if webhook_data["charge_external_id"].present?
      charge_id = webhook_data["charge_external_id"]
      unless charge_id.is_a?(String) && charge_id.length <= 255
        @errors << "Invalid charge_external_id format or length"
      end
    end

    # Validate currency code
    if webhook_data["currency"].present?
      currency = webhook_data["currency"]
      unless currency.is_a?(String) && currency.length == 3 && currency.match?(/\A[A-Z]{3}\z/)
        @errors << "Invalid currency format: #{currency}"
      end
    end
  end

  def self.validate_signature(payload, signature, secret)
    # Webhook signature validation (would use actual webhook provider's method)
    expected_signature = OpenSSL::HMAC.hexdigest("SHA256", secret, payload)

    # Secure comparison to prevent timing attacks
    ActiveSupport::SecurityUtils.secure_compare(
      "sha256=#{expected_signature}",
      signature
    )
  end
end
