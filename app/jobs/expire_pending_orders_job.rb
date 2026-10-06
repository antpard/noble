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

    stripe_session = StripeCheckoutSession.retrieve(session_id: order.stripe_checkout_session_id)
    return if stripe_session.status == "complete" || stripe_session.payment_status == "paid"

    if stripe_session.status == "open"
      stripe_session = StripeCheckoutSession.expire(session_id: order.stripe_checkout_session_id)
    end
    return unless stripe_session.status == "expired" && stripe_session.payment_status != "paid"

    order.reload
    order.expire_payment! if order.payment_status == "pending" && order.status == "awaiting_payment"
  rescue Stripe::StripeError
    Rails.logger.warn("Could not reconcile Stripe Checkout Session for order #{order.id}")
  end
end
