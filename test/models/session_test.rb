require "test_helper"

class SessionTest < ActiveSupport::TestCase
  test "belongs to a user" do
    session = Session.new

    assert_not session.valid?
    assert_includes session.errors[:user], "must exist"
  end

  test "describes a mobile Chrome session" do
    session = Session.new(user_agent: "Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/128.0.0.0 Mobile Safari/537.36")

    assert_equal "Chrome · mobile", session.device_label
  end

  test "describes an unknown desktop session safely" do
    session = Session.new(user_agent: "some-custom-client")

    assert_equal "Unknown browser · desktop", session.device_label
  end
end
