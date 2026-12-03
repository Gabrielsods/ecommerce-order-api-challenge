class Order < ApplicationRecord
  belongs_to :user
  has_many :order_items
  has_many :products, through: :order_items

  after_save :set_total_price

  after_update :revert_stock, if: :cancelled?

  enum :status, {
    pending: 0,
    confirmed: 1,
    cancelled: 2
  }, default: :pending

  def set_total_price
    return if total.present?
    self.total = order_items.includes(:product).sum { |item| item.product.price * item.quantity }
    save!
  end

  def decrease_stock
    order_items.includes(:product).each do |item|
      product = item.product
      product.stock -= item.quantity
      product.save!
    end
  end

  def revert_stock
    order_items.includes(:product).each do |item|
      product = item.product
      product.stock += item.quantity
      product.save!
    end
  end
end
