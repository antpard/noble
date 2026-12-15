module Payments
  class Gateway
    class Error < StandardError; end
    class ConfigurationError < Error; end
    class InvalidWebhook < Error; end

    def self.default
      StripeGateway.new
    end

    def create_checkout_session(order:)
      raise NotImplementedError, "payment gateways must create checkout sessions"
    end

    def retrieve_checkout_session(session_id:)
      raise NotImplementedError, "payment gateways must retrieve checkout sessions"
    end

    def expire_checkout_session(session_id:)
      raise NotImplementedError, "payment gateways must expire checkout sessions"
    end

    def parse_webhook_event(raw_body:, signature:)
      raise NotImplementedError, "payment gateways must parse signed webhook events"
    end
  end
end
