class Wine < ApplicationRecord
  has_one_attached :photo
  TYPES = %w[Red White Rosé Sparkling Orange].freeze
  SORTS = %w[name price_low price_high].freeze
  LOW_STOCK_THRESHOLD = 3

  scope :published, -> { where(active: true) }
  scope :active, -> { published }
  scope :inactive, -> { where(active: false) }
  scope :available, -> { published.where("stock > 0").order(:name) }
  scope :in_stock, -> { where("stock > 0") }
  scope :low_stock, -> { where(stock: 1..LOW_STOCK_THRESHOLD) }
  scope :out_of_stock, -> { where(stock: 0) }

  validates :price_cents, numericality: { only_integer: true, greater_than: 0 }
  validates :stock, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  validates :occasion, presence: true
  validate :photo_is_supported_image

  def self.search(term)
    return all if term.blank?

    pattern = "%#{sanitize_sql_like(term.to_s.strip)}%"
    where("name ILIKE :pattern OR producer ILIKE :pattern OR slug ILIKE :pattern OR wine_type ILIKE :pattern OR region ILIKE :pattern OR country ILIKE :pattern", pattern:)
  end

  def photo_or_fallback
    return "wines/fallback.svg" unless photo.attached?

    photo.variant(resize_to_limit: [ 1200, 1200 ], format: :webp, saver: { quality: 82 })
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

  def low_stock?
    stock.positive? && stock <= LOW_STOCK_THRESHOLD
  end

  def out_of_stock?
    stock.zero?
  end

  def adjust_stock!(value)
    parsed_value = Integer(value, exception: false)
    raise ArgumentError, "stock must be a non-negative integer" unless parsed_value && parsed_value >= 0

    self.class.transaction do
      lock!
      update!(stock: parsed_value)
    end
    self
  end

  def to_param
    slug
  end

  def availability_label
    return I18n.t("wine.unavailable") if stock.zero?
    return I18n.t("wine.only_left", count: stock) if stock <= 2

    I18n.t("wine.in_stock")
  end

  def wine_type_label
    I18n.t("wine_types.#{wine_type.to_s.parameterize.underscore}", default: wine_type)
  end

  def localized(attribute)
    I18n.t("content.wines.#{slug}.#{attribute}", default: public_send(attribute))
  end

  def related
    self.class.available
      .where.not(id:)
      .where("region = :region OR wine_type = :wine_type", region:, wine_type:)
      .limit(3)
  end

  private

  def photo_is_supported_image
    return unless photo.attached?

    unless photo.blob.content_type.in?(%w[image/jpeg image/png image/webp])
      errors.add(:photo, "must be a JPEG, PNG, or WebP image")
    end
    errors.add(:photo, "must be 10 MB or smaller") if photo.blob.byte_size > 10.megabytes
  end
end
