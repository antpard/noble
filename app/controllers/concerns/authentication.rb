module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
      update_session_activity
      Current.session
    end

    def find_session_by_cookie
      session_id = session[:user_session_id] || cookies.signed[:user_session_id]
      Session.find_by(id: session_id) if session_id
    end

    def update_session_activity
      return unless Current.session
      return unless Current.session.last_seen_at
      return if Current.session.last_seen_at > 5.minutes.ago

      Current.session.update_column(:last_seen_at, Time.current)
    end

    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to new_session_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || root_url
    end

    def start_new_session_for(user)
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |user_session|
        Current.session = user_session
        session[:user_session_id] = user_session.id
        cookies.permanent.signed[:user_session_id] = { value: user_session.id, httponly: true, same_site: :lax }
      end
    end

    def terminate_session
      Current.session.destroy
      session.delete(:user_session_id)
      cookies.delete(:user_session_id)
    end
end
