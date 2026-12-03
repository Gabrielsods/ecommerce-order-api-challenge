class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product, foreign_key: :product_id

  validates :product_id, presence: true
  validates :quantity, numericality: { greater_than: 0 }
  validate :sufficient_stock

  before_save :set_unit_price

  after_save :update_stock_after_save

  def set_unit_price
    self.unit_price = product.price
  end

  def update_stock!(quantity_change)
    product.update!(stock: product.stock - quantity_change)
  end

  def update_stock_after_save
    update_stock!(quantity)
  end

  def ensure_stock
    if product.stock < quantity
      errors.add(:quantity, "exceeds available stock")
      throw(:abort)
    end
  end

  def sufficient_stock
    if product && product.stock < quantity
      errors.add(:quantity, "exceeds available stock")
    end
  end
end
