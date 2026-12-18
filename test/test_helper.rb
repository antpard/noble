ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "test_helpers/session_test_helper"
require_relative "test_helpers/payment_gateway_test_helper"

I18n.locale = :en
Rails.application.routes.default_url_options[:locale] = :en

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all
  include PaymentGatewayTestHelper

    # Add more helper methods to be used by all tests here...
  end
end
