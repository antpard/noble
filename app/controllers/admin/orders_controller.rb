require "csv"

module Admin
  class OrdersController < BaseController
    ORDERS_PER_PAGE = 20

    def index
      @query = params[:q].to_s.strip
      @selected_status = Order::STATUSES.include?(params[:status].to_s) ? params[:status].to_s : ""
      @from_date = parse_date(params[:from])
      @to_date = parse_date(params[:to])
      orders = Order.includes(:user).order(created_at: :desc)
      orders = orders.where(status: @selected_status) if @selected_status.present?
      orders = orders.where(created_at: @from_date.beginning_of_day..) if @from_date
      orders = orders.where(created_at: ..@to_date.end_of_day) if @to_date
      if @query.present?
        pattern = "%#{Order.sanitize_sql_like(@query)}%"
        orders = orders.where("reference ILIKE :pattern OR email ILIKE :pattern OR name ILIKE :pattern", pattern:)
      end

      respond_to do |format|
        format.html do
          @total_orders = orders.count
          @page = [ params[:page].to_i, 1 ].max
          @total_pages = [ (@total_orders.to_f / ORDERS_PER_PAGE).ceil, 1 ].max
          @page = @total_pages if @page > @total_pages
          @orders = orders.offset((@page - 1) * ORDERS_PER_PAGE).limit(ORDERS_PER_PAGE)
        end
        format.csv { send_data orders_csv(orders), filename: "orders-#{Date.current}.csv", type: "text/csv" }
      end
    end

    def show
      @order = Order.includes(:items, :user).find(params[:id])
      @latest_audit_event = latest_audit_event_for(@order)
    end

    def update_status
      @order = Order.find(params[:id])
      Order.transaction do
        before = @order.status
        @order.advance_to!(status_params)
        AdminAuditEvent.record!(actor: Current.user, action: "order.status_changed", record: @order, before: { status: before }, after: { status: @order.status })
      end
      respond_to do |format|
        format.html { redirect_to admin_order_path(@order.id), notice: "Order status updated." }
        format.turbo_stream do
          @latest_audit_event = latest_audit_event_for(@order)
          flash.now[:notice] = "Order status updated."
          render :update_status
        end
      end
    rescue ArgumentError => error
      @order ||= Order.find(params[:id])
      @order.errors.add(:base, error.message)
      @latest_audit_event = latest_audit_event_for(@order)
      respond_to do |format|
        format.html { render :show, status: :unprocessable_entity }
        format.turbo_stream { render :update_status, status: :unprocessable_entity }
      end
    end

    private

    def status_params
      params.expect(:status)
    end

    def latest_audit_event_for(record)
      AdminAuditEvent.includes(:user).where(auditable: record).order(created_at: :desc).first
    end

    def parse_date(value)
      Date.iso8601(value.to_s) if value.present?
    rescue Date::Error
      nil
    end

    def orders_csv(orders)
      CSV.generate(headers: true) do |csv|
        csv << %w[reference status payment_status customer email subtotal_cents shipping_cents total_cents created_at]
        orders.each do |order|
          csv << [ order.reference, order.status, order.payment_status, order.name, order.email,
                   order.subtotal_cents, order.shipping_cents, order.total_cents, order.created_at.iso8601 ]
        end
      end
    end
  end
end
