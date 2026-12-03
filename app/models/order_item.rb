class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product, foreign_key: :product_id

  validates :product_id, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validate :sufficient_stock

  before_save :set_unit_price

  after_save :decrease_stock

  private

  def set_unit_price
    self.unit_price = product.price
  end

  def sufficient_stock
    if product && product.stock < quantity
      errors.add(:quantity, "exceeds available stock")
    end
  end
  def decrease_stock
    with_lock do
      product.stock -= quantity
      product.save!
    end
  end
end
