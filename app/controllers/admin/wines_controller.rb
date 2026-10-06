module Admin
  class WinesController < BaseController
    def index
      @wines = Wine.order(:name)
      @wines = @wines.active if params[:status] == "active"
      @wines = @wines.inactive if params[:status] == "inactive"
      @wines = @wines.search(params[:q]) if params[:q].present?
      @wines = @wines.in_stock if params[:stock_status] == "in_stock"
      @wines = @wines.low_stock if params[:stock_status] == "low_stock"
      @wines = @wines.out_of_stock if params[:stock_status] == "out_of_stock"
    end

    def new
      @wine = Wine.new(active: true)
    end

    def create
      @wine = Wine.new(wine_params)
      if Wine.transaction do
        @wine.save && AdminAuditEvent.record!(actor: Current.user, action: "wine.created", record: @wine, before: {}, after: @wine.attributes.slice(*audit_wine_fields))
      end
        redirect_to admin_wines_path, notice: "Wine created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @wine = Wine.find(params[:id])
      @latest_audit_event = latest_audit_event_for(@wine)
    end

    def update
      @wine = Wine.find(params[:id])
      before = @wine.attributes.slice(*audit_wine_fields)
      if Wine.transaction do
        @wine.update(wine_params) && begin
          changed_before = before.slice(*@wine.previous_changes.keys)
          changed_after = @wine.attributes.slice(*changed_before.keys)
          AdminAuditEvent.record!(actor: Current.user, action: "wine.updated", record: @wine, before: changed_before, after: changed_after) if changed_before.any?
          true
        end
      end
        redirect_to admin_wines_path, notice: "Wine updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def toggle_visibility
      wine = Wine.find(params[:id])
      Wine.transaction do
        before = wine.active
        wine.update!(active: !wine.active)
        AdminAuditEvent.record!(actor: Current.user, action: "wine.visibility_changed", record: wine, before: { active: before }, after: { active: wine.active })
      end
      redirect_to admin_wines_path, notice: wine.active? ? "Wine published." : "Wine hidden."
    end

    def stock
      wine = Wine.find(params[:id])
      Wine.transaction do
        before = wine.stock
        wine.adjust_stock!(stock_params[:stock])
        AdminAuditEvent.record!(actor: Current.user, action: "wine.stock_changed", record: wine, before: { stock: before }, after: { stock: wine.stock })
      end
      redirect_to admin_wines_path, notice: "Stock updated."
    rescue ArgumentError => error
      @wines = Wine.order(:name)
      @stock_error = error.message
      render :index, status: :unprocessable_entity
    end

    def bulk_update
      wines = selected_wines
      action = params[:bulk_action].to_s

      Wine.transaction do
        case action
        when "publish", "hide"
          update_visibility_in_bulk(wines, action == "publish")
        when "set_stock"
          update_stock_in_bulk(wines)
        else
          raise ArgumentError, "choose a bulk action"
        end
      end

      redirect_to admin_wines_path, notice: "Updated #{wines.size} #{wines.size == 1 ? "wine" : "wines"}."
    rescue ArgumentError, ActiveRecord::RecordInvalid => error
      redirect_to admin_wines_path, alert: error.message
    end

    private

    def wine_params
      params.expect(wine: %i[name producer slug wine_type region country vintage price_cents stock tasting_notes pairing occasion visual_tone])
    end

    def stock_params
      params.expect(stock: [ :stock ])
    end

    def audit_wine_fields
      %w[name producer slug wine_type region country vintage price_cents stock tasting_notes pairing occasion visual_tone active]
    end

    def latest_audit_event_for(record)
      AdminAuditEvent.includes(:user).where(auditable: record).order(created_at: :desc).first
    end

    def selected_wines
      ids = Array(params[:wine_ids]).filter_map { |id| Integer(id, exception: false) }
      wines = Wine.where(id: ids).order(:id)
      raise ArgumentError, "select at least one wine" if ids.empty? || wines.size != ids.uniq.size

      wines
    end

    def update_visibility_in_bulk(wines, active)
      wines.each do |wine|
        before = wine.active
        wine.update!(active:)
        AdminAuditEvent.record!(actor: Current.user, action: "wine.visibility_changed", record: wine, before: { active: before }, after: { active: }) unless before == active
      end
    end

    def update_stock_in_bulk(wines)
      stock = Integer(params[:stock], exception: false)
      raise ArgumentError, "stock must be a non-negative integer" unless stock && stock >= 0

      wines.each do |wine|
        before = wine.stock
        wine.adjust_stock!(stock)
        AdminAuditEvent.record!(actor: Current.user, action: "wine.stock_changed", record: wine, before: { stock: before }, after: { stock: }) unless before == stock
      end
    end
  end
end
