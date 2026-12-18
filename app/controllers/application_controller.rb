class ApplicationController < ActionController::Base
  include Authentication
  around_action :switch_locale

  def default_url_options
    { locale: (I18n.locale unless I18n.locale == I18n.default_locale) }
  end

  private

  def switch_locale(&action)
    locale = if controller_path.start_with?("admin/")
      :en
    else
      request.path_parameters[:locale].presence_in(I18n.available_locales.map(&:to_s)) || I18n.default_locale
    end
    I18n.with_locale(locale, &action)
  end

  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
