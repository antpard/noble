module Payments
  class ProcessWebhookEvent
    def self.call(event:)
      new(event).call
    end

    def initialize(event)
      @event = event
      @object = event.data.object
    end

    def call
      raise ArgumentError, "Stripe event is missing its ID or type" if @event.id.blank? || @event.type.blank?

      StripeWebhookEvent.transaction do
        record = StripeWebhookEvent.create_or_find_by!(stripe_event_id: @event.id) do |new_record|
          new_record.event_type = @event.type
          new_record.stripe_resource_id = @object&.id
        end
        record.lock!
        return record if record.processed_at

        outcome = process_event
        record.update!(
          event_type: @event.type,
          stripe_resource_id: @object&.id,
          order: @order,
          processing_status: outcome,
          processed_at: Time.current
        )
        record
      end
    end

    private

    def process_event
      case @event.type
      when "checkout.session.completed", "checkout.session.async_payment_succeeded"
        process_successful_checkout ? "processed" : "ignored"
      when "checkout.session.async_payment_failed"
        close_checkout("failed") ? "processed" : "ignored"
      when "checkout.session.expired"
        close_checkout("expired") ? "processed" : "ignored"
      when "charge.refunded"
        process_refund ? "processed" : "ignored"
      else
        "ignored"
      end
    end

    def process_successful_checkout
      order = matching_order_for_session
      return false unless order && @object.status == "complete" && @object.payment_status == "paid"
      return false unless order.payment_status == "pending" && order.status == "awaiting_payment"

      payment_intent_id = stripe_id(@object.payment_intent)
      order.update!(stripe_payment_intent_id: payment_intent_id) if payment_intent_id.present?
      order.mark_paid!
      true
    end

    def close_checkout(payment_status)
      order = matching_order_for_session
      return false unless order && @object.payment_status == "unpaid"
      return false unless order.payment_status == "pending" && order.status == "awaiting_payment"
      return false if payment_status == "failed" && @object.status != "complete"
      return false if payment_status == "expired" && @object.status != "expired"

      payment_status == "failed" ? order.fail_payment! : order.expire_payment!
      true
    end

    def process_refund
      payment_intent_id = stripe_id(@object.payment_intent)
      return false if payment_intent_id.blank?

      order = Order.lock.find_by(stripe_payment_intent_id: payment_intent_id)
      return false unless order

      @order = order
      return false unless full_eur_refund?
      return false unless order.payment_status.in?(%w[paid refunded])

      order.mark_refunded! if order.payment_status == "paid"
      true
    end

    def matching_order_for_session
      return @order if @order
      return nil unless @object.object == "checkout.session" && @object.id.present?

      order = Order.lock.find_by(stripe_checkout_session_id: @object.id)
      return nil unless order
      return nil unless @object.client_reference_id.to_s == order.id.to_s
      return nil unless @object.metadata&.[]("order_id").to_s == order.id.to_s
      return nil unless @object.amount_total == order.total_cents
      return nil unless @object.currency.to_s.downcase == "eur"

      @order = order
    end

    def full_eur_refund?
      @object.object == "charge" && @object.currency.to_s.downcase == "eur" &&
        @object.refunded == true && @object.amount == @order.total_cents &&
        @object.amount_refunded == @order.total_cents
    end

    def stripe_id(value)
      value.respond_to?(:id) ? value.id : value
    end
  end
end
