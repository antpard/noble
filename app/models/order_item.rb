class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :wine

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }
  validates :unit_price_cents, :line_total_cents, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
