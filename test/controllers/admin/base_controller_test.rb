require "test_helper"

class AdminBaseControllerTest < ActionDispatch::IntegrationTest
  test "anonymous users are sent to sign in" do
    get admin_wines_path

    assert_redirected_to new_session_path
  end

  test "customers receive forbidden" do
    sign_in_as(users(:one))

    get admin_wines_path

    assert_response :forbidden
  end

  test "admins are allowed through" do
    sign_in_as(users(:admin))

    get admin_wines_path

    assert_response :success
  end
end
