module SessionTestHelper
  def sign_in_as(user)
    Current.session = user.sessions.create!

    request = ActionDispatch::Request.new(Rails.application.env_config.dup)
    request.cookie_jar.tap do |cookie_jar|
      cookie_jar.signed[:user_session_id] = Current.session.id
      cookies["user_session_id"] = cookie_jar[:user_session_id]
    end
  end

  def sign_out
    Current.session&.destroy!
    cookies.delete("user_session_id")
  end
end

ActiveSupport.on_load(:action_dispatch_integration_test) do
  include SessionTestHelper
end
