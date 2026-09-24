class Wine < ApplicationRecord
  TYPES = %w[Red White Rosé Sparkling Orange].freeze
  SORTS = %w[name price_low price_high].freeze

  scope :published, -> { where(active: true) }
  scope :active, -> { published }
  scope :inactive, -> { where(active: false) }
  scope :available, -> { published.where("stock > 0").order(:name) }

  validates :price_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :occasion, presence: true

  def self.search(term)
    return all if term.blank?

    pattern = "%#{sanitize_sql_like(term.to_s.strip)}%"
    where("name ILIKE :pattern OR producer ILIKE :pattern OR region ILIKE :pattern", pattern:)
  end

  def self.filter(type: nil, region: nil, price_max: nil, availability: "available", sort: "name")
    relation = availability == "all" ? published : available
    relation = relation.where(wine_type: type) if TYPES.include?(type)
    relation = relation.where(region:) if region.present?
    relation = relation.where("price_cents <= ?", price_max.to_i) if price_max.present? && price_max.to_i.positive?
    relation = relation.order(price_cents: :asc, name: :asc) if sort == "price_low"
    relation = relation.order(price_cents: :desc, name: :asc) if sort == "price_high"
    relation
  end

  def price
    price_cents / 100.0
  end

  def to_param
    slug
  end

  def availability_label
    return "Unavailable" if stock.zero?
    return "Only #{stock} left" if stock <= 2

    "In stock"
  end

  def related
    self.class.available
      .where.not(id:)
      .where("region = :region OR wine_type = :wine_type", region:, wine_type:)
      .limit(3)
  end
end
