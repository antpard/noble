class Wine < ApplicationRecord
  TYPES = %w[Red White Rosé Sparkling Orange].freeze

  scope :available, -> { where("stock > 0").order(:name) }

  validates :price_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def self.search(term)
    return all if term.blank?

    pattern = "%#{sanitize_sql_like(term.to_s.strip)}%"
    where("name ILIKE :pattern OR producer ILIKE :pattern OR region ILIKE :pattern", pattern:)
  end

  def self.filter(type: nil, region: nil, price_max: nil)
    relation = available
    relation = relation.where(wine_type: type) if TYPES.include?(type)
    relation = relation.where(region:) if region.present?
    relation = relation.where("price_cents <= ?", price_max.to_i) if price_max.present? && price_max.to_i.positive?
    relation
  end

  def price
    price_cents / 100.0
  end

  def to_param
    slug
  end
end
