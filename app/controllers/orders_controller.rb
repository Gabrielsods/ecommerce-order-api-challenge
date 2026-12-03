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

      if @order.save
        render json: { order: @order.reload, items: @order.order_items }, status: :created
      else
        render json: @order.errors, status: :unprocessable_entity
      end
    end
  end

  def cancel
    @order = Order.find(params[:id])

    if (@order.pending? || @order.confirmed?) && @order.update(status: "cancelled")
      render json: @order
    else
      render json: @order.errors, status: :unprocessable_entity
    end
  end

  private

  def order_params
    params.require(:order).permit(:user_id, items: [ :product_id, :quantity ], status: [])
  end

  def order_filter_params
    params.fetch(:order, {}).permit(:user_id, :status, :product_id)
  end

  def create_order_items
    return unless order_params[:items]
    order_params[:items].each do |item|
      @order.order_items.build(product_id: item[:product_id], quantity: item[:quantity])
    end
  end

  def filter_orders
    @orders = Order.all
    @orders = @orders.where(user_id: order_filter_params[:user_id]) if order_filter_params[:user_id].present?
    @orders = @orders.where(status: order_filter_params[:status]) if order_filter_params[:status].present?
    @orders = @orders.joins(:order_items).where(order_items: { product_id: order_filter_params[:product_id] }) if order_filter_params[:product_id].present?
    @orders
  end
end
