require 'rails_helper'

RSpec.describe "Orders", type: :request do
    let(:user)        { User.create(name: "Test User", email: "test@example.com") }
    let(:product)     { Product.create(name: "Test Product", price: 10.0, stock: 10) }
    let(:order)       { Order.create(user: user, total: 10.0) }
    let!(:order_item) { OrderItem.create!(product_id: product.id, order: order, quantity: 1) }

  describe "GET /orders" do
    describe "when at least one order exists" do
      it "returns the single order" do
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
      describe "when filtering by user ID, status, and product ID" do
        it "returns matching orders" do
          get "/orders", params: { order: { user_id: user.id, status: "confirmed", product_id: product.id } }
          expect(response).to have_http_status(:success)
          expect(JSON.parse(response.body).size).to eq(1)
        end
      end
    end

    describe "when no filters are provided" do
      it "returns a successful response" do
        get "/orders", params: { order: {} }
        expect(response).to have_http_status(:success)
      end
    end
  end

  describe "GET /orders/:id" do
    it "returns a successful response" do
      get "/orders/#{order.id}"
      expect(response).to have_http_status(:success)
    end
  end

  describe "POST /orders" do
    let(:order_item) { nil }

    it "creates an order and returns its total and item details" do
      post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)["order"]["id"]).to be_present
      expect(JSON.parse(response.body)["order"]["total"]).to eq("10.0")
      expect(JSON.parse(response.body)["items"].first["product_id"]).to eq(product.id)
      expect(JSON.parse(response.body)["items"].first["quantity"]).to eq(1)
      expect(JSON.parse(response.body)["items"].first["unit_price"]).to eq(product.price.to_s("F"))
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

    describe "when the requested quantity is negative" do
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

    describe "after a successful order" do
      it "reduces the product's stock by the ordered quantity" do
        product.update(stock: 10)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        expect(product.reload.stock).to eq(9)
      end
    end

    describe "when the request contains an empty list of items" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        post "/orders", params: { order: { user_id: user.id, items: [] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    describe "when two requests compete for the last unit" do
      it "creates one order and rejects the other request with HTTP 422" do
        product.update(stock: 1)
        statuses = concurrent_requests do |session|
          session.post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1 } ] } }
        end
        expect(statuses.count { |s| s == 201 }).to eq(1)
        expect(statuses.count { |s| s == 422 }).to eq(1)
      end
    end

    describe "when the unit price includes cents" do
      it "stores the total for two units at 9.99 each as 19.98" do
        product.update(price: 9.99, stock: 10)
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 2 } ] } }
        expect(response).to have_http_status(:created)
        order = Order.last
        expect(order.total).to eq(19.98)
      end
    end

    describe "when the requested quantity is fractional" do
      it "returns HTTP 422 (Unprocessable Entity)" do
        post "/orders", params: { order: { user_id: user.id, items: [ { product_id: product.id, quantity: 1.5 } ] } }
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe "PATCH /orders/:id/cancel" do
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

    describe "when concurrent requests attempt to cancel two orders" do
      let!(:second_order) { Order.create(user: user, status: :confirmed) }

      it "returns one HTTP 204 response and one HTTP 422 response" do
        order.update(status: :confirmed)
        statuses = concurrent_requests do |session|
          session.patch "/orders/#{order.id}/cancel"
          session.patch "/orders/#{second_order.id}/cancel"
        end
        expect(statuses.count { |s| s == 204 }).to eq(1)
        expect(statuses.count { |s| s == 422 }).to eq(1)
      end
    end
  end
end
