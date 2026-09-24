module Internal
  class FunnelController < ApplicationController
    allow_unauthenticated_access
    before_action :ensure_internal_access

    def show
      requested_days = params[:days].to_i
      @days = params[:days].present? ? requested_days.clamp(1, 90) : 30
      @report = FunnelEvent.funnel_report(since: @days.days.ago)
    end

    private

    def ensure_internal_access
      head :not_found unless Rails.env.development? || Rails.env.test?
    end
  end
end
