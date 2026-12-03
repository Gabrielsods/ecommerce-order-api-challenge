require 'rails_helper'

RSpec.describe "Orders", type: :request do
    let(:user)        { User.create(name: "Test User", email: "test@example.com") }
    let(:product)     { Product.create(name: "Test Product", price: 10.0, stock: 10) }
    let(:order)       { Order.create(user: user, total: 10.0) }
    let!(:order_item) { OrderItem.create!(product_id: product.id, order: order, quantity: 1) }

  describe "GET /index" do
    describe "when order list exists" do
      it "returns http success" do
        get "/orders", params: { order: {} }
        expect(response).to have_http_status(:success)
        expect(JSON.parse(response.body).size).to eq(1)
      end

      describe "when filtering orders" do
        it "returns filtered orders" do
          get "/orders", params: { order: { user_id: user.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by status" do
        it "returns filtered orders" do
          get "/orders", params: { order: { status: "pending" } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by product_id" do
        it "returns filtered orders" do
          get "/orders", params: { order: { product_id: product.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
      describe "when filtering orders by multiple criteria" do
        it "returns filtered orders" do
          get "/orders", params: { order: { user_id: user.id, status: "pending", product_id: product.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
    end

    describe "when order list does not exist" do
      it "returns http success" do
        get "/orders", params: { order: {} }
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "GET /show" do
    it "returns http success" do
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

    describe "when user does not exist" do
      it "returns http unprocessable entity" do
        post "/orders", params: { order: { user_id: nil, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when product does not exist" do
      it "returns http unprocessable entity" do
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: nil, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "passing invalid quantity" do
      it "returns http unprocessable entity" do
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: -1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when quantity exceeds stock" do
      it "returns http unprocessable entity" do
        product.update(stock: 0)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when order creation fails due to stock issues" do
      it "returns http unprocessable entity" do
        product.update(stock: 0)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "stock is decreased" do
      it "decreases the stock of the product" do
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

    describe "when order is already cancelled" do
      it "returns http unprocessable entity" do
        order.update(status: :cancelled)
        patch "/orders/#{order.id}/cancel"
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "reverting stock on cancellation" do
      it "increases the stock of the product when order is cancelled" do
        expect(product.reload.stock).to eq(9)
        patch "/orders/#{order.id}/cancel"
        expect(product.reload.stock).to eq(10)
      end
    end
  end
end
