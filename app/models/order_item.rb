class OrderItem < ApplicationRecord
  class InsufficientStockError < StandardError; end

  belongs_to :order
  belongs_to :product, foreign_key: :product_id

  validates :product_id, presence: true
  validates :quantity, numericality: { only_integer: true, greater_than: 0 }

  before_save :set_unit_price

  after_save :decrease_stock

  private

  def set_unit_price
    self.unit_price = product.price
  end

  def decrease_stock
    product.with_lock do
      raise InsufficientStockError, "Insufficient stock" if product.stock < quantity

      product.update!(stock: product.stock - quantity)
    end
  end
end
