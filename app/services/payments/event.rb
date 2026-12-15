module Payments
  Event = Data.define(
    :id,
    :type,
    :resource_type,
    :resource_id,
    :order_id,
    :metadata_order_id,
    :status,
    :payment_status,
    :amount_cents,
    :currency,
    :payment_intent_id,
    :refunded,
    :amount_refunded_cents
  )
end
