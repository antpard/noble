module PaymentGatewayTestHelper
  def with_payment_gateway(gateway)
    singleton = Payments::Gateway.singleton_class
    original = singleton.instance_method(:default)
    singleton.define_method(:default) { gateway }
    yield
  ensure
    singleton.define_method(:default, original)
  end
end
