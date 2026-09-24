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
      if @wine.save
        redirect_to admin_wines_path, notice: "Wine created."
      else
        render :new, status: :unprocessable_entity
      end
    end

    def edit
      @wine = Wine.find(params[:id])
    end

    def update
      @wine = Wine.find(params[:id])
      if @wine.update(wine_params)
        redirect_to admin_wines_path, notice: "Wine updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def toggle_visibility
      wine = Wine.find(params[:id])
      wine.update!(active: !wine.active)
      redirect_to admin_wines_path, notice: wine.active? ? "Wine published." : "Wine hidden."
    end

    def stock
      wine = Wine.find(params[:id])
      wine.adjust_stock!(stock_params[:stock])
      redirect_to admin_wines_path, notice: "Stock updated."
    rescue ArgumentError => error
      @wines = Wine.order(:name)
      @stock_error = error.message
      render :index, status: :unprocessable_entity
    end

    private

    def wine_params
      params.expect(wine: %i[name producer slug wine_type region country vintage price_cents stock tasting_notes pairing occasion visual_tone])
    end

    def stock_params
      params.expect(stock: [ :stock ])
    end
  end
end
