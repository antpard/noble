class ExpirePendingOrdersJob < ApplicationJob
  queue_as :default

  def perform
    Order.where(payment_status: "pending", status: "awaiting_payment")
      .where("reservation_expires_at <= ?", Time.current)
      .where.not(stripe_checkout_session_id: nil)
      .find_each { |order| reconcile(order) }
  end

  private

  def reconcile(order)
    return unless order.reservation_expires_at && order.reservation_expires_at <= Time.current
    return unless order.payment_status == "pending" && order.status == "awaiting_payment"

    gateway = Payments::Gateway.default
    payment_session = gateway.retrieve_checkout_session(session_id: order.stripe_checkout_session_id)
    return if payment_session.status == "complete" || payment_session.payment_status == "paid"

    if payment_session.status == "open"
      payment_session = gateway.expire_checkout_session(session_id: order.stripe_checkout_session_id)
    end
    return unless payment_session.status == "expired" && payment_session.payment_status != "paid"

    order.reload
    order.expire_payment! if order.payment_status == "pending" && order.status == "awaiting_payment"
  rescue Payments::Gateway::Error
    Rails.logger.warn("Could not reconcile Stripe Checkout Session for order #{order.id}")
  end
end
