class Cart
  Item = Data.define(:wine, :quantity, :line_total_cents)

  def initialize(session)
    @session = session
    @session["cart"] ||= {}
  end

  def add(wine, quantity)
    update(wine, current_quantity(wine) + positive_quantity(quantity))
  end

  def update(wine, quantity)
    @session["cart"][wine.id.to_s] = bounded_quantity(wine, quantity)
  end

  def remove(wine)
    @session["cart"].delete(wine.id.to_s)
  end

  def items
    @session["cart"].filter_map do |wine_id, quantity|
      wine = Wine.find_by(id: wine_id)
      next if wine.nil? || wine.stock.to_i <= 0

      safe_quantity = bounded_quantity(wine, quantity)
      Item.new(wine, safe_quantity, wine.price_cents * safe_quantity)
    end
  end

  def unavailable_items
    @session["cart"].filter_map do |wine_id, quantity|
      wine = Wine.find_by(id: wine_id)
      next if wine.nil? || wine.stock.to_i.positive?

      Item.new(wine, positive_quantity(quantity), 0)
    end
  end

  def subtotal_cents
    items.sum(&:line_total_cents)
  end

  def total_quantity
    @session["cart"].sum do |wine_id, quantity|
      wine = Wine.find_by(id: wine_id)
      wine ? positive_quantity(quantity) : 0
    end
  end

  def empty?
    items.empty?
  end

  def state
    @session
  end

  private

  def current_quantity(wine)
    @session["cart"][wine.id.to_s].to_i
  end

  def positive_quantity(quantity)
    parsed = Integer(quantity, exception: false).to_i
    parsed.positive? ? parsed : 1
  end

  def bounded_quantity(wine, quantity)
    [ positive_quantity(quantity), wine.stock.to_i ].min
  end
end
