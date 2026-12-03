# Day 2 Challenge: E-commerce Order API

**Level:** Intermediate  
**Stack:** Ruby on Rails API, PostgreSQL, RSpec  
**Suggested duration:** 90–120 minutes

## 1. Scenario

You're building the backend for a small e-commerce platform.

Customers can browse products and create orders containing multiple products. When an order is created, the system must reserve the required inventory.

Your task is to implement the order creation and cancellation flow.

## 2. Data model

Create these models:

### User
- `name`: string
- `email`: string

### Product
- `name`: string
- `price`: decimal
- `stock`: integer

### Order
- `user_id`: reference
- `status`: string (`pending`, `confirmed`, `cancelled`)
- `total`: decimal

### OrderItem
- `order_id`: reference
- `product_id`: reference
- `quantity`: integer
- `unit_price`: decimal

Define the appropriate associations and validations.

## 3. Required endpoints

| Method | Endpoint | Behavior |
|---|---|---|
| POST | `/orders` | Create an order |
| GET | `/orders` | List orders |
| GET | `/orders/:id` | Show an order |
| PATCH | `/orders/:id/cancel` | Cancel an order |

### Create order

Example request:

```json
{
  "user_id": 1,
  "items": [
    { "product_id": 1, "quantity": 2 },
    { "product_id": 2, "quantity": 1 }
  ]
}
```

Expected behavior:

1. Verify that the user exists.
2. Verify that all products exist.
3. Verify that quantities are positive integers.
4. Verify that sufficient stock exists for every product.
5. Create the order and its items.
6. Calculate the total using the current product prices.
7. Decrease the stock for each product.
8. Return the created order.

### Cancel order

When cancelling an order:

1. Only `pending` or `confirmed` orders can be cancelled.
2. Restore the quantities to the respective products' stock.
3. Change the order status to `cancelled`.
4. Prevent stock from being restored more than once.

### List orders

Support these optional filters:

- `user_id`
- `status`
- `product_id`

Order results by newest first.

## 4. Business rules

- An order must contain at least one item.
- A product cannot be ordered with zero or negative quantity.
- Stock cannot become negative.
- The order total must be calculated on the backend.
- The order item must preserve the product price at purchase time.
- If any item cannot be purchased, the entire order must fail.
- Cancelling an order must restore stock exactly once.

## 5. Technical requirements

- Rails API mode
- PostgreSQL
- RSpec
- ActiveRecord transactions
- Proper HTTP status codes
- Strong parameters
- Meaningful model/service validations

You can organize the business logic however you think is appropriate. No specific service-object structure is prescribed.

## 6. Suggested time allocation

| Task | Time |
|---|---:|
| Understand requirements and setup | 10 min |
| Models, associations, migrations | 20 min |
| Order creation | 25 min |
| Cancellation | 15 min |
| Filtering and endpoints | 15 min |
| Tests and edge cases | 25 min |

## 7. Tests to write

At minimum, cover:

- Successful order creation.
- Order creation with insufficient stock.
- Order creation with multiple products.
- Invalid quantities.
- A nonexistent product.
- Rollback when one item fails.
- Correct total calculation.
- Cancellation restoring inventory.
- Preventing double cancellation.
- Filtering orders by product.
- Two concurrent requests trying to purchase the last available unit.

## 8. Interview bonus

If you finish early, consider these questions:

1. Why should order creation use a database transaction?
2. What happens if two customers try to buy the last unit simultaneously?
3. Would you use pessimistic or optimistic locking for inventory updates? Why?
4. Why store `unit_price` in `OrderItem` instead of always reading `Product.price`?
5. What happens if the application crashes halfway through cancellation?

## 9. Completion criteria

Your goal is to build a working API, not a perfect architecture. Make reasonable decisions and be prepared to explain them.

When reviewing your implementation, be ready to discuss:

- Correctness of the business rules.
- Transaction boundaries and rollback behavior.
- Concurrency and inventory consistency.
- Rails conventions and code organization.
- Test coverage and edge cases.

**Challenge rule:** Try to solve the problem before looking for a reference solution.
