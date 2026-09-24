module Admin
  class OrdersController < BaseController
    def index
      @query = params[:q].to_s.strip
      @selected_status = Order::STATUSES.include?(params[:status].to_s) ? params[:status].to_s : ""
      @orders = Order.includes(:user).order(created_at: :desc)
      @orders = @orders.where(status: @selected_status) if @selected_status.present?
      if @query.present?
        pattern = "%#{Order.sanitize_sql_like(@query)}%"
        @orders = @orders.where("reference ILIKE :pattern OR email ILIKE :pattern OR name ILIKE :pattern", pattern:)
      end
    end

    def show
      @order = Order.includes(:items, :user).find(params[:id])
      @audit_events = audit_events_for(@order)
    end

    def update_status
      @order = Order.find(params[:id])
      Order.transaction do
        before = @order.status
        @order.advance_to!(status_params)
        AdminAuditEvent.record!(actor: Current.user, action: "order.status_changed", record: @order, before: { status: before }, after: { status: @order.status })
      end
      redirect_to admin_order_path(@order.id), notice: "Order status updated."
    rescue ArgumentError => error
      @order ||= Order.find(params[:id])
      @order.errors.add(:base, error.message)
      @audit_events = audit_events_for(@order)
      render :show, status: :unprocessable_entity
    end

    private

    def status_params
      params.expect(:status)
    end

    def audit_events_for(record)
      AdminAuditEvent.includes(:user).where(auditable: record).order(created_at: :desc).limit(50)
    end
  end
end
