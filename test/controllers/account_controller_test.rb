require "test_helper"

class AccountControllerTest < ActionDispatch::IntegrationTest
  test "redirects anonymous visitors to sign in" do
    get account_path

    assert_redirected_to new_session_path
  end

  test "shows only the signed in user's orders" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    other_user = User.create!(name: "Luis", email_address: "luis@example.com", password: "secret123", password_confirmation: "secret123")
    user.orders.create!(
      reference: "NBL-OWN",
      name: "Ana",
      email: "ana@example.com",
      phone: "+34 600 000 000",
      address: "Calle del Vino 7",
      city: "Madrid",
      postal_code: "28001",
      delivery_method: "standard",
      subtotal_cents: 1850
    )
    other_user.orders.create!(
      reference: "NBL-OTHER",
      name: "Luis",
      email: "luis@example.com",
      phone: "+34 600 000 001",
      address: "Calle del Vino 8",
      city: "Madrid",
      postal_code: "28002",
      delivery_method: "standard",
      subtotal_cents: 1850
    )
    sign_in_as(user)

    get account_path

    assert_response :success
    assert_select "body", /NBL-OWN/
    assert_select "body", { text: /NBL-OTHER/, count: 0 }
  end

  test "anonymous header offers sign in and account creation" do
    get root_path

    assert_response :success
    assert_select "a[href='#{new_session_path}']", /Sign in/
    assert_select "a[href='#{new_user_path}']", /Create account/
  end

  test "authenticated header offers account and sign out" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    get root_path

    assert_response :success
    assert_select "a[href='#{account_path}']", /Account/
    assert_select "a[href='#{account_path(anchor: "orders-heading")}']", count: 0
    assert_select "a[href='#{account_sessions_path}']", count: 0
    assert_select ".site-nav__welcome", /Hi, Ana/
    assert_select "form[action='#{session_path}'] input[name='_method'][value='delete']"
  end

  test "anonymous visitors cannot edit their account" do
    get edit_account_path

    assert_redirected_to new_session_path
  end

  test "authenticated users see their saved contact details" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", phone: "+34 600 000 000", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    get edit_account_path

    assert_response :success
    assert_select "input[name='user[name]'][value='Ana']"
    assert_select "input[name='user[email_address]'][value='ana@example.com']"
    assert_select "input[name='user[phone]'][value='+34 600 000 000']"
  end

  test "updates account details and normalizes email" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    patch account_path, params: { user: { name: "Ana Maria", email_address: "  ANA.MARIA@EXAMPLE.COM ", phone: "+34 611 111 111" } }

    assert_redirected_to account_path
    assert_equal({ "name" => "Ana Maria", "email_address" => "ana.maria@example.com", "phone" => "+34 611 111 111" }, user.reload.attributes.slice("name", "email_address", "phone"))
  end

  test "duplicate email renders errors and keeps submitted details" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    User.create!(name: "Luis", email_address: "luis@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    patch account_path, params: { user: { name: "Ana Nueva", email_address: "luis@example.com", phone: "+34 622 222 222" } }

    assert_response :unprocessable_entity
    assert_select "input[name='user[name]'][value='Ana Nueva']"
    assert_select "input[name='user[email_address]'][value='luis@example.com']"
    assert_select "input[name='user[phone]'][value='+34 622 222 222']"
    assert_equal "ana@example.com", user.reload.email_address
  end

  test "account update cannot change another user's record through extra parameters" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    other_user = User.create!(name: "Luis", email_address: "luis@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)

    patch account_path, params: { user: { name: "Ana Nueva", email_address: "ana.nueva@example.com", phone: "+34 633 333 333" }, user_id: other_user.id }

    assert_redirected_to account_path
    assert_equal "Ana Nueva", user.reload.name
    assert_equal "Luis", other_user.reload.name
  end

  test "shows only the signed in user's sessions" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    other_user = User.create!(name: "Luis", email_address: "luis@example.com", password: "secret123", password_confirmation: "secret123")
    current_session = user.sessions.create!(user_agent: "Current browser", ip_address: "127.0.0.1")
    user.sessions.create!(user_agent: "Old browser", ip_address: "10.0.0.1")
    other_user.sessions.create!(user_agent: "Other browser", ip_address: "10.0.0.2")
    sign_in_as(user)

    get account_sessions_path

    assert_response :success
    assert_select "body", /Unknown browser · desktop/
    assert_select "body", /Signed in session/
    assert_select "body", { text: /Other browser/, count: 0 }
    assert_select "body", /This device/
    assert_equal current_session.user_id, user.id
  end

  test "updates the current session activity timestamp" do
    user = User.create!(name: "Ana", email_address: "ana-activity@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    Current.session.update_column(:last_seen_at, 10.minutes.ago)

    get account_path

    assert_in_delta Time.current, Current.session.reload.last_seen_at, 2.seconds
  end

  test "revokes one own session but not another user's session" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    other_user = User.create!(name: "Luis", email_address: "luis@example.com", password: "secret123", password_confirmation: "secret123")
    session_to_revoke = user.sessions.create!
    other_session = other_user.sessions.create!
    sign_in_as(user)

    delete account_session_path(session_to_revoke)

    assert_redirected_to account_sessions_path
    assert_not Session.exists?(session_to_revoke.id)

    sign_in_as(user)
    delete account_session_path(other_session)

    assert_response :not_found
    assert Session.exists?(other_session.id)
  end

  test "cannot revoke the current session through its URL" do
    user = User.create!(name: "Ana", email_address: "ana-current@example.com", password: "secret123", password_confirmation: "secret123")
    sign_in_as(user)
    current_session_id = Current.session.id

    delete account_session_path(current_session_id)

    assert_response :not_found
    assert Session.exists?(current_session_id)
  end

  test "revokes other sessions but keeps the current session" do
    user = User.create!(name: "Ana", email_address: "ana@example.com", password: "secret123", password_confirmation: "secret123")
    user.sessions.create!
    sign_in_as(user)
    current_session_id = Current.session.id
    old_session_ids = user.sessions.where.not(id: current_session_id).pluck(:id)

    delete account_other_sessions_path

    assert_redirected_to account_sessions_path
    assert Session.exists?(current_session_id)
    assert_empty Session.where(id: old_session_ids)
  end
end
