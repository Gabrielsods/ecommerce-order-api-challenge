class Order < ApplicationRecord
  belongs_to :user
  has_many :order_items
  has_many :products, through: :order_items

  after_save :set_total_price
  after_create_commit :update_status, on: :create

  after_update :revert_stock, if: :cancelled?

  enum :status, {
    pending: 0,
    confirmed: 1,
    cancelled: 2
  }, default: :pending

  private

  def set_total_price
    return if total.present?
    self.total = order_items.includes(:product).sum { |item| item.product.price * item.quantity }
    save!
  end

  def revert_stock
    order_items.includes(:product).each do |item|
      item.with_lock do
        product = item.product
        product.stock += item.quantity
        product.save!
      end
    end
  end

  def update_status
    update!(status: :confirmed)
  end
end
