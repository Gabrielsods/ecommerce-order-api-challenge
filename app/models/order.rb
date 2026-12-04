class Order < ApplicationRecord
  belongs_to :user
  has_many :order_items
  has_many :products, through: :order_items

  validate :prevent_updates_to_cancelled_order, on: :update

  after_create :set_total_price
  after_create_commit :update_status, on: :create

  after_update :revert_stock, if: -> { saved_change_to_status?(to: "cancelled") }

  enum :status, {
    pending: 0,
    confirmed: 1,
    cancelled: 2
  }, default: :pending

  private

  def set_total_price
    return if order_items.empty?

    total_price = order_items.sum do |item|
      item.unit_price * item.quantity
    end
    update_columns(total: total_price)
  end

  def revert_stock
    order_items.includes(:product).each do |item|
      item.product.with_lock do
        item.product.stock += item.quantity
        item.product.save!
      end
    end
  end

  def update_status
    update!(status: :confirmed)
  end

  def prevent_updates_to_cancelled_order
    if status_in_database == "cancelled"
      raise ActiveRecord::RecordInvalid.new(self), "Order has already been cancelled"
    end
  end
end
