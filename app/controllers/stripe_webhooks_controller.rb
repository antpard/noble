class StripeWebhooksController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection

  def create
    event = Payments::Gateway.default.parse_webhook_event(
      raw_body: request.raw_post,
      signature: request.get_header("HTTP_STRIPE_SIGNATURE")
    )
    Payments::ProcessWebhookEvent.call(event:)
    head :ok
  rescue Payments::Gateway::InvalidWebhook, JSON::ParserError, ArgumentError
    head :bad_request
  rescue StandardError => error
    Rails.logger.error("Stripe webhook processing failed: #{error.class}")
    head :internal_server_error
  end
end
