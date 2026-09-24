class PasswordsController < ApplicationController
  allow_unauthenticated_access
  before_action :require_authentication, only: %i[ edit_authenticated update_authenticated ]
  before_action :set_user_by_token, only: %i[ edit update ]
  rate_limit to: 10, within: 3.minutes, only: :create, with: -> { redirect_to new_password_path, alert: "Too many attempts. Try again later." }
  rate_limit to: 10, within: 3.minutes, only: :update_authenticated, name: "authenticated-password", with: -> { redirect_to edit_account_password_path, alert: "Too many attempts. Try again later." }

  def new
  end

  def create
    if user = User.find_by(email_address: params[:email_address])
      PasswordsMailer.reset(user).deliver_later
    end

    redirect_to new_session_path, notice: "Password reset instructions sent (if user with that email address exists)."
  end

  def edit
  end

  def update
    if @user.update(params.permit(:password, :password_confirmation))
      @user.sessions.destroy_all
      redirect_to new_session_path, notice: "Password has been reset."
    else
      redirect_to edit_password_path(params[:token]), alert: "Passwords did not match."
    end
  end

  def edit_authenticated
  end

  def update_authenticated
    unless Current.user.authenticate(params[:current_password])
      Current.user.errors.add(:base, "Current password is incorrect.")
      return render :edit_authenticated, status: :unprocessable_entity
    end

    if Current.user.update(password_params)
      Current.user.sessions.where.not(id: Current.session.id).destroy_all
      redirect_to account_path, notice: "Password updated. Other sessions were signed out."
    else
      render :edit_authenticated, status: :unprocessable_entity
    end
  end

  private
    def set_user_by_token
      @user = User.find_by_password_reset_token!(params[:token])
    rescue ActiveSupport::MessageVerifier::InvalidSignature
      redirect_to new_password_path, alert: "Password reset link is invalid or has expired."
    end

    def password_params
      params.permit(:password, :password_confirmation)
    end
end
