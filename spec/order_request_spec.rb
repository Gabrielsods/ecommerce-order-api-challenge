require 'rails_helper'

RSpec.describe "Orders", type: :request do
    let(:user)        { User.create(name: "Test User", email: "test@example.com") }
    let(:product)     { Product.create(name: "Test Product", price: 10.0, stock: 10) }
    let(:order)       { Order.create(user: user, total: 10.0) }
    let!(:order_item) { OrderItem.create!(product_id: product.id, order: order, quantity: 1) }

  describe "GET /index" do
    describe "when there are orders" do
      it "returns a successful HTTP response" do
        get "/orders", params: { order: {} }
        expect(response).to have_http_status(:success)
        expect(JSON.parse(response.body).size).to eq(1)
      end

      describe "when filtering orders by user ID" do
        it "returns matching orders" do
          get "/orders", params: { order: { user_id: user.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by status" do
        it "returns matching orders" do
          get "/orders", params: { order: { status: "confirmed" } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by product ID" do
        it "returns matching orders" do
          get "/orders", params: { order: { product_id: product.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by multiple criteria" do
        it "returns matching orders" do
          get "/orders", params: { order: { user_id: user.id, status: "confirmed", product_id: product.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
    end

    describe "when no filters are provided" do
      it "returns a successful HTTP response" do
        get "/orders", params: { order: {} }
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "GET /show" do
    it "returns a successful HTTP response" do
      get "/orders/#{order.id}"
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /create" do
    let(:order_item) { nil }

    it "creates a new order" do
      post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)["order"]["id"]).to be_present
      expect(JSON.parse(response.body)["order"]["total"]).to eq(10.0)
      expect(JSON.parse(response.body)["items"].first["product_id"]).to eq(product.id)
      expect(JSON.parse(response.body)["items"].first["quantity"]).to eq(1)
      expect(JSON.parse(response.body)["items"].first["unit_price"]).to eq(product.price)
    end

    describe "when the user ID is missing" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        post "/orders", params: { order: { user_id: nil, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when the product ID is missing" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: nil, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when the quantity is invalid" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: -1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when the requested quantity exceeds available stock" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        product.update(stock: 0)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when the product is out of stock" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        product.update(stock: 0)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when an order is created" do
      it "reduces the product's stock by the ordered quantity" do
        product.update(stock: 10)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(product.reload.stock).to eq(9)
      end
    end
  end

  describe "PATCH /cancel" do
    it "cancels the order" do
      patch "/orders/#{order.id}/cancel"
      expect(response).to have_http_status(:success)
      order.reload
      expect(order.status).to eq("cancelled")
    end

    describe "when the order has already been cancelled" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        order.update(status: :cancelled)
        patch "/orders/#{order.id}/cancel"
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when an order is cancelled" do
      it "restores the ordered quantity to the product's stock" do
        expect(product.reload.stock).to eq(9)
        patch "/orders/#{order.id}/cancel"
        expect(product.reload.stock).to eq(10)
      end
    end
  end
end
