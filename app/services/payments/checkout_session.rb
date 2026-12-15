module Payments
  CheckoutSession = Data.define(:id, :url, :status, :payment_status)
end
