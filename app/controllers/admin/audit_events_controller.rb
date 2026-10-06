module Admin
  class AuditEventsController < BaseController
    def index
      @selected_action = AdminAuditEvent::ACTIONS.include?(params[:event_action].to_s) ? params[:event_action].to_s : ""
      @selected_user_id = valid_user_id(params[:user_id])
      @selected_auditable_type = %w[Wine Order].include?(params[:auditable_type].to_s) ? params[:auditable_type].to_s : ""
      @selected_auditable_id = valid_auditable_id(params[:auditable_id])
      @from_date = parse_date(params[:from])
      @to_date = parse_date(params[:to])
      @audit_events = AdminAuditEvent.includes(:user, :auditable).order(created_at: :desc)
      @audit_events = @audit_events.where(action: @selected_action) if @selected_action.present?
      @audit_events = @audit_events.where(user_id: @selected_user_id) if @selected_user_id
      @audit_events = @audit_events.where(auditable_type: @selected_auditable_type) if @selected_auditable_type.present?
      @audit_events = @audit_events.where(auditable_id: @selected_auditable_id) if @selected_auditable_id
      @audit_events = @audit_events.where(created_at: @from_date.beginning_of_day..) if @from_date
      @audit_events = @audit_events.where(created_at: ..@to_date.end_of_day) if @to_date
      @audit_events = @audit_events.limit(100)
      @admin_users = User.where(role: "admin").order(:name)
    end

    private

    def valid_user_id(value)
      user_id = Integer(value, exception: false)
      user_id if user_id && User.exists?(id: user_id, role: "admin")
    end

    def valid_auditable_id(value)
      Integer(value, exception: false)&.then { |id| id if id.positive? }
    end

    def parse_date(value)
      Date.iso8601(value.to_s) if value.present?
    rescue Date::Error
      nil
    end
  end
end
