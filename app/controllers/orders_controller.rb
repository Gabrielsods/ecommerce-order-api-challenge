class OrdersController < ApplicationController
  def index
    @order = filter_orders.order(created_at: :desc)
    render json: @order
  end

  def show
    @order = Order.find(params[:id])
    render json: @order
  end

  def create
    @order = Order.new(user_id: order_params[:user_id])
    @order.with_lock do
      create_order_items

      raise ActiveRecord::RecordInvalid.new(@order) if order_params[:items].blank?

      if @order.save
        render json: { order: @order.reload, items: @order.order_items }, status: :created
      else
        render json: @order.errors, status: :unprocessable_entity
      end
    end
  rescue OrderItem::InsufficientStockError, ActiveRecord::RecordInvalid => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def cancel
    Order.transaction do
      order = Order.lock.find(params[:id])
      order.update!(status: :cancelled)
    end
  rescue ActiveRecord::RecordInvalid, OrderItem::InsufficientStockError => e
    render json: { error: e.message }, status: :unprocessable_entity
  end

  private

  def order_params
    params.require(:order).permit(:user_id, items: [ :product_id, :quantity ], status: [])
  end

  def order_filter_params
    params.fetch(:order, {}).permit(:user_id, :status, :product_id)
  end

  def filter_orders
    @orders = Order.all
    @orders = @orders.where(user_id: order_filter_params[:user_id]) if order_filter_params[:user_id].present?
    @orders = @orders.where(status: order_filter_params[:status]) if order_filter_params[:status].present?
    @orders = @orders.joins(:order_items).where(order_items: { product_id: order_filter_params[:product_id] }) if order_filter_params[:product_id].present?
    @orders
  end

  def create_order_items
    order_params[:items].each do |item|
      @order.order_items.build(product_id: item[:product_id], quantity: item[:quantity])
    end
  end
end
