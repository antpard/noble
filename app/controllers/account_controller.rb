class AccountController < ApplicationController
  def show
    @orders = Current.user.orders.includes(:items).order(created_at: :desc)
  end

  def edit
  end

  def update
    if Current.user.update(account_params)
      redirect_to account_path, notice: I18n.t("notices.account_updated")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def sessions
    @sessions = Current.user.sessions.order(updated_at: :desc)
  end

  def destroy_session
    session = Current.user.sessions.find_by(id: params[:id])

    if session.nil? || session == Current.session
      head :not_found
    else
      session.destroy
      redirect_to account_sessions_path, notice: I18n.t("notices.session_revoked")
    end
  end

  def destroy_other_sessions
    Current.user.sessions.where.not(id: Current.session.id).destroy_all
    redirect_to account_sessions_path, notice: I18n.t("notices.other_sessions_revoked")
  end

  private
    def account_params
      params.expect(user: %i[name email_address phone])
    end
end
