module AdminAuthorization
  extend ActiveSupport::Concern

  included do
    before_action :require_admin
  end

  private

  def require_admin
    return if Current.user&.admin?

    head :forbidden
  end
end
