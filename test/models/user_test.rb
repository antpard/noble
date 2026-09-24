require "test_helper"

class UserTest < ActiveSupport::TestCase
  test "downcases and strips email_address" do
    user = User.new(email_address: " DOWNCASED@EXAMPLE.COM ")
    assert_equal("downcased@example.com", user.email_address)
  end

  test "authenticates with its password" do
    user = User.create!(name: "User", email_address: "user@example.com", password: "secret123", password_confirmation: "secret123")

    assert_equal user, User.authenticate_by(email_address: user.email_address, password: "secret123")
    assert_nil User.authenticate_by(email_address: user.email_address, password: "wrong-password")
  end

  test "requires a name and a minimum password length" do
    user = User.new(name: "", email_address: "user@example.com", password: "short", password_confirmation: "short")

    assert_not user.valid?
    assert_includes user.errors[:name], "can't be blank"
    assert_includes user.errors[:password], "is too short (minimum is 8 characters)"
  end

  test "stores an optional phone number" do
    user = User.new(name: "User", email_address: "user@example.com", phone: "+34 600 000 000")

    assert_equal "+34 600 000 000", user.phone
  end

  test "users default to customer and only admins satisfy admin?" do
    user = User.new(name: "New user", email_address: "new@example.com", password: "password")

    assert_equal "customer", user.role
    assert_not user.admin?
    user.role = "admin"
    assert user.admin?
  end

  test "user rejects unknown roles" do
    user = users(:one)
    user.role = "owner"

    assert_not user.valid?
    assert_includes user.errors[:role], "is not included in the list"
  end
end
