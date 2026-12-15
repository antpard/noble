# Compatibility entry point for callers that still use the original service name.
class StripeWebhookProcessor
  def self.call(event:)
    Payments::ProcessWebhookEvent.call(event:)
  end
end
