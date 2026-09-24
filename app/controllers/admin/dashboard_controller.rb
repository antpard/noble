module Admin
  class DashboardController < BaseController
    def show
      @order_counts = Order.group(:status).count
      @pending_orders = Order.where(status: %w[received preparing]).count
      @recent_orders = Order.order(created_at: :desc).limit(5)
      @stock_alert_wines = Wine.where(stock: 0..Wine::LOW_STOCK_THRESHOLD).order(:stock, :name).limit(8)
      @out_of_stock_count = Wine.out_of_stock.count
      @low_stock_count = Wine.low_stock.count
    end
  end
end
