module Admin
  class DashboardController < BaseController
    def show
      @orders_needing_attention = Order.where("payment_status = 'pending' OR (payment_status = 'paid' AND status IN ('received', 'preparing'))").order(created_at: :desc).limit(5)
      @stock_alert_wines = Wine.where(stock: 0..Wine::LOW_STOCK_THRESHOLD).order(:stock, :name).limit(8)
    end
  end
end
