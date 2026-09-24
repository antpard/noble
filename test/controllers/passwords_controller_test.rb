require "test_helper"

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  setup { @user = User.take }
  setup { Rails.cache.clear }

  test "new" do
    get new_password_path
    assert_response :success
    assert_select "main .auth-card"
    assert_select "main form.auth-form input.input"
    assert_select "main form.auth-form input.button.button--primary"
    assert_select "form[action='#{passwords_path}']"
    assert_select "input[name='email_address']"
    assert_select "label[for='email_address']", /Email address/
  end

  test "create" do
    post passwords_path, params: { email_address: @user.email_address }
    assert_enqueued_email_with PasswordsMailer, :reset, args: [ @user ]
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "create for an unknown user redirects but sends no mail" do
    post passwords_path, params: { email_address: "missing-user@example.com" }
    assert_enqueued_emails 0
    assert_redirected_to new_session_path

    follow_redirect!
    assert_notice "reset instructions sent"
  end

  test "edit" do
    get edit_password_path(@user.password_reset_token)
    assert_response :success
    assert_select "main .auth-card"
    assert_select "main form.auth-form input.input"
  end

  test "edit with invalid password reset token" do
    get edit_password_path("invalid token")
    assert_redirected_to new_password_path

    follow_redirect!
    assert_notice "reset link is invalid"
  end

  test "update" do
    assert_changes -> { @user.reload.password_digest } do
      put password_path(@user.password_reset_token), params: { password: "newpassword", password_confirmation: "newpassword" }
      assert_redirected_to new_session_path
    end

    follow_redirect!
    assert_notice "Password has been reset"
  end

  test "update with non matching passwords" do
    token = @user.password_reset_token
    assert_no_changes -> { @user.reload.password_digest } do
      put password_path(token), params: { password: "no", password_confirmation: "match" }
      assert_redirected_to edit_password_path(token)
    end

    follow_redirect!
    assert_notice "Passwords did not match"
  end

  test "anonymous visitors cannot access authenticated password change" do
    get edit_account_password_path

    assert_redirected_to new_session_path
  end

  test "authenticated users can change password and keep their current session" do
    user = User.create!(name: "Ana", email_address: "change@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    old_session = user.sessions.create!
    current_session_id = Current.session.id

    patch account_password_path, params: { current_password: "secret123", password: "newsecret", password_confirmation: "newsecret" }

    assert_redirected_to account_path
    assert User.authenticate_by(email_address: user.email_address, password: "newsecret")
    assert Session.exists?(current_session_id)
    assert_not Session.exists?(old_session.id)
  end

  test "authenticated users see the password change form" do
    user = User.create!(name: "Ana", email_address: "password-form@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    get edit_account_password_path

    assert_response :success
    assert_select "input[name='current_password']"
  end

  test "incorrect current password does not change password or sessions" do
    user = User.create!(name: "Ana", email_address: "wrong@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    old_session = user.sessions.create!
    old_digest = user.password_digest

    patch account_password_path, params: { current_password: "wrong-password", password: "newsecret", password_confirmation: "newsecret" }

    assert_response :unprocessable_entity
    assert_equal old_digest, user.reload.password_digest
    assert Session.exists?(Current.session.id)
    assert Session.exists?(old_session.id)
  end

  test "mismatched new passwords do not change password or sessions" do
    user = User.create!(name: "Ana", email_address: "mismatch@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    old_session = user.sessions.create!
    old_digest = user.password_digest

    patch account_password_path, params: { current_password: "secret123", password: "newsecret", password_confirmation: "different" }

    assert_response :unprocessable_entity
    assert_equal old_digest, user.reload.password_digest
    assert Session.exists?(Current.session.id)
    assert Session.exists?(old_session.id)
  end

  test "short new password does not change password or sessions" do
    user = User.create!(name: "Ana", email_address: "short-password@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    old_session = user.sessions.create!
    old_digest = user.password_digest

    patch account_password_path, params: { current_password: "secret123", password: "short", password_confirmation: "short" }

    assert_response :unprocessable_entity
    assert_equal old_digest, user.reload.password_digest
    assert Session.exists?(Current.session.id)
    assert Session.exists?(old_session.id)
  end

  test "rate limits repeated password reset requests" do
    Rails.cache.write("rate-limit:passwords:127.0.0.1", 10)

    post passwords_path, params: { email_address: "missing@example.com" }

    assert_redirected_to new_password_path
    follow_redirect!
    assert_select "[role='alert']", /Too many attempts/
  end

  test "rate limits repeated authenticated password changes" do
    user = User.create!(name: "Ana", email_address: "rate-password@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    Current.session = user.sessions.order(created_at: :desc).first
    Rails.cache.write("rate-limit:passwords:authenticated-password:127.0.0.1", 10)

    patch account_password_path, params: { current_password: "wrong-password", password: "newsecret", password_confirmation: "newsecret" }

    assert_redirected_to edit_account_password_path
    assert_equal "Too many attempts. Try again later.", flash[:alert]
  end

  private
    def assert_notice(text)
      assert_select "div", /#{text}/
    end
end
