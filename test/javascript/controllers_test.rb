require "test_helper"

class JavascriptControllersTest < ActiveSupport::TestCase
  test "registers only the storefront controller entrypoints" do
    source = Rails.root.join("app/javascript/controllers/index.js").read

    assert_includes source, 'import mobileNavController from "controllers/mobile_nav_controller"'
    assert_includes source, 'application.register("mobile-nav", mobileNavController)'
    assert_not_includes source, "eagerLoadControllersFrom"
    assert_not Rails.root.join("app/javascript/controllers/hello_controller.js").exist?
  end
end
