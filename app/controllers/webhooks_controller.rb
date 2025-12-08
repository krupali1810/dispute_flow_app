class WebhooksController < ApplicationController
  skip_before_action :authenticate_user!
  skip_before_action :verify_authenticity_token

  def disputes
    webhook_data = webhook_params.to_h

    # Validate webhook signature if configured
    if Rails.application.credentials.webhook_secret.present?
      signature = request.headers["X-Webhook-Signature"]
      unless Webhooks::ValidationService.validate_signature(request.raw_post, signature, Rails.application.credentials.webhook_secret)
        render json: { error: "Invalid signature" }, status: 401
        return
      end
    end

    # Validate webhook payload using service
    validator = Webhooks::ValidationService.new(webhook_data)
    unless validator.valid?
      render json: { errors: validator.errors }, status: 400
      return
    end

    # Generate idempotency key
    idempotency_key = params[:idempotency_key] || Webhooks::IdempotencyService.generate_key(webhook_data)
    idempotency_service = Webhooks::IdempotencyService.new(idempotency_key)

    # Check for duplicate processing
    if idempotency_service.processed?
      cached_result = idempotency_service.get_cached_result
      render json: { message: "Already processed", result: cached_result }, status: 200
      return
    end

    # Process the webhook using service
    processor = Webhooks::DisputeProcessorService.new(
      webhook_data: webhook_data,
      idempotency_key: idempotency_key
    )

    result = processor.call

    if result.result[:success]
      # Cache the successful result
      idempotency_service.cache_result(result.result)

      render json: {
        message: result.result[:message],
        dispute_id: result.result[:dispute]&.id
      }, status: 200
    else
      render json: {
        error: result.result[:message]
      }, status: 422
    end

  rescue StandardError => e
    Rails.logger.error "Webhook controller error: #{e.message}"
    Rails.logger.error e.backtrace.join("\n")
    render json: { error: "Internal server error" }, status: 500
  end

  private

  def webhook_params
    @webhook_params ||= params.permit(
      :charge_external_id, :dispute_external_id, :amount_cents,
      :currency, :event_type, :occurred_at, :status, :reason, :external_id
    )
  end
end
