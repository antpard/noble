require "test_helper"

class UsersControllerTest < ActionDispatch::IntegrationTest
  test "renders the registration form" do
    get new_user_path

    assert_response :success
    assert_select "form[action*='/users']"
    assert_select "main .auth-card"
    assert_select "main .auth-card__eyebrow", /A place for your bottles/
    assert_select "main form.auth-form"
    assert_select "main form.auth-form input.input"
    assert_select "main form.auth-form input.button.button--primary"
    assert_select "input[name='user[name]']"
    assert_select "input[name='user[email_address]']"
    assert_select "input[name='user[password]']"
    assert_select "input[name='user[password_confirmation]']"
  end

  test "valid registration creates a user and signs them in" do
    assert_difference "User.count", 1 do
      post users_path, params: {
        user: {
          name: "Ana García",
          email_address: "  ANA@EXAMPLE.COM ",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end

    assert_redirected_to root_path
    assert_equal "ana@example.com", User.order(:created_at).last.email_address
  end

  test "registration returns an anonymous buyer to checkout" do
    get checkout_path
    assert_redirected_to new_session_path

    post users_path, params: {
      user: {
        name: "Ana García",
        email_address: "buyer@example.com",
        password: "secret123",
        password_confirmation: "secret123"
      }
    }

    assert_redirected_to checkout_url
  end

  test "invalid registration renders errors without creating a user" do
    assert_no_difference "User.count" do
      post users_path, params: {
        user: {
          name: "",
          email_address: "user@example.com",
          password: "short",
          password_confirmation: "different"
        }
      }
    end

    assert_response :unprocessable_entity
    assert_select "[role='alert']"
  end

  test "duplicate normalized email is rejected" do
    User.create!(name: "Existing", email_address: "user@example.com", password: "secret123", password_confirmation: "secret123")

    assert_no_difference "User.count" do
      post users_path, params: {
        user: {
          name: "Another",
          email_address: " USER@EXAMPLE.COM ",
          password: "secret123",
          password_confirmation: "secret123"
        }
      }
    end

    assert_response :unprocessable_entity
  end
end
