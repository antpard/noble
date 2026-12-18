class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    @locale = I18n.locale
    mail subject: I18n.t("password.email_subject"), to: user.email_address
  end
end
