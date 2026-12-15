class StripeWebhooksController < ApplicationController
  allow_unauthenticated_access
  skip_forgery_protection

  def create
    event = Stripe::Webhook.construct_event(
      request.raw_post,
      request.get_header("HTTP_STRIPE_SIGNATURE"),
      webhook_secret
    )
    Payments::ProcessWebhookEvent.call(event:)
    head :ok
  rescue Stripe::SignatureVerificationError, JSON::ParserError, ArgumentError
    head :bad_request
  rescue StandardError => error
    Rails.logger.error("Stripe webhook processing failed: #{error.class}")
    head :internal_server_error
  end

  private

  def webhook_secret
    secret = ENV["STRIPE_WEBHOOK_SECRET"]
    raise StripeCheckoutSession::ConfigurationError, "STRIPE_WEBHOOK_SECRET must be configured" if secret.blank?

    secret
  end
end
