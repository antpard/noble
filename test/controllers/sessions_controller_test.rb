require "test_helper"

class SessionsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }
  setup { Rails.cache.clear }

  test "new" do
    get new_session_path
    assert_response :success
    assert_select "form[action*='/session']"
    assert_select "main .auth-card"
    assert_select "main .auth-card__eyebrow", /Welcome back/
    assert_select "main form.auth-form"
    assert_select "main form.auth-form input.input"
    assert_select "main form.auth-form input.button.button--primary"
    assert_select "input[name='email_address']"
    assert_select "input[name='password']"
    assert_select "label[for='email_address']", /Email address/
    assert_select "label[for='password']", /Password/
  end

  test "create with valid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "password" }

    assert_redirected_to root_path
    assert cookies[:user_session_id]
  end

  test "create with invalid credentials" do
    post session_path, params: { email_address: @user.email_address, password: "wrong" }

    assert_redirected_to new_session_path
    assert_nil cookies[:user_session_id]
  end

  test "destroy" do
    sign_in_as(User.take)

    delete session_path

    assert_redirected_to new_session_path
    assert_empty cookies[:user_session_id]
  end

  test "valid credentials create a session" do
    user = User.create!(name: "User", email_address: "user@example.com", password: "secret123", password_confirmation: "secret123")

    post session_path, params: { email_address: user.email_address, password: "secret123" }

    assert_redirected_to root_path
  end

  test "rate limits repeated login attempts" do
    Rails.cache.write("rate-limit:sessions:127.0.0.1", 10)

    post session_path, params: { email_address: "missing@example.com", password: "wrong" }

    assert_redirected_to new_session_path
    follow_redirect!
    assert_select "[role='alert']", /Too many attempts/
  end
end
