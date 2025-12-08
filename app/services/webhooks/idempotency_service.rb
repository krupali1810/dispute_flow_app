class Webhooks::IdempotencyService
  IDEMPOTENCY_EXPIRY = 24.hours

  attr_reader :key, :cached_result

  def initialize(key)
    @key = "webhook_idempotency:#{key}"
  end

  def processed?
    @cached_result = Rails.cache.read(@key)
    @cached_result.present?
  end

  def cache_result(result_data)
    Rails.cache.write(@key, result_data, expires_in: IDEMPOTENCY_EXPIRY)
  end

  def get_cached_result
    @cached_result || Rails.cache.read(@key)
  end

  def self.generate_key(webhook_data)
    # Generate a consistent key based on webhook content
    content_hash = Digest::SHA256.hexdigest([
      webhook_data["external_id"],
      webhook_data["event_type"],
      webhook_data["occurred_at"],
      webhook_data["version"]
    ].compact.join("-"))

    "#{webhook_data['event_type']}-#{content_hash}"
  end

  def self.cleanup_expired_keys
    # This would need Redis SCAN in a real implementation
    # For now, Rails.cache handles TTL automatically
    Rails.logger.info "Idempotency key cleanup completed"
  end
end
