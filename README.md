# Coupons Management API

A robust RESTful API built with Ruby on Rails to manage and apply various types of e-commerce discount coupons.

## Tech Stack

-   **Framework:** Ruby on Rails 8.0.4 (API-ready)
-   **Database:** PostgreSQL (with JSONB support)
-   **Architecture:** Strategy Pattern for coupon logic (Open/Closed Principle)
-   **Validation:** Custom type-based JSONB structure validation

## Design Philosophy

The system uses the **Strategy Pattern** to handle different coupon types.
-   **Extensibility:** Adding a new coupon type (e.g., "Category-wise") requires only creating a new class in `app/services/coupons/` and registering it in `StrategyResolver`.
-   **Consistency:** Each strategy implements a common interface (`applicable?`, `calculate_discount`, `apply`), ensuring a predictable controller flow.
-   **Persistence:** Uses a single `coupons` table with a `details` JSONB column. This matches the flexible nature of coupons while keeping the schema clean and queryable.

## Implemented Coupon Types

| Type | Logic | Requirements in `details` |
| :--- | :--- | :--- |
| **Cart-wise** | Flat % discount if cart total > threshold. | `threshold`, `discount` |
| **Product-wise** | % discount on a specific product only. | `product_id`, `discount` |
| **BxGy** | Buy X of A, get Y of B free (with repetition limit). | `buy_products`, `get_products`, `repetition_limit` |

## Edge Cases & Design Considerations

As per the requirements, here are the cases considered, categorized by implementation status.

### 1. Implemented Scenarios & Edge Cases
-   **Cart-wise Threshold:** Discount only applies if `total > threshold`. If equal, it does not apply (exclusive).
-   **Product-wise Presence:** Discount only applies if the specific `product_id` is present in the cart.
-   **BxGy Application Logic:**
    -   Sums quantities across multiple "Buy" options.
    -   Handles repetition limits (if buy 6 get 2, but limit is 1, only 1 is given).
    -   Increases item quantity in the response if the "Get" item is free.
-   **Expiration Logic:** API filters out expired coupons in `/applicable-coupons` and rejects them in `/apply-coupon` with a 410 Gone status.
-   **Zero/Negative Totals:** The API ensures `final_price` never goes below 0.
-   **Non-existent Coupons:** Custom 404 handling for `/apply-coupon/{id}`.

### 2. Cases Thought Of (Unimplemented)
These cases were considered for a production system but omitted here for simplicity/time:
-   **Coupon Stacking:** Currently, only one coupon can be applied via `/apply-coupon/{id}`. A "Best Coupon" logic could be added to `/applicable-coupons` to suggest the highest discount.
-   **Usage Limits:** "Only valid for first 100 users" or "One use per customer". This would require a `coupon_usages` table.
-   **Maximum Discount Caps:** Cart-wise coupons often have a "10% off up to ₹500" rule.
-   **Minimum Quantity per Item:** "Buy at least 5 of X to get 10% off X".
-   **Category-based Coupons:** Applying discounts to all items in an "Electronics" category.
-   **Exclude Sale Items:** Coupons often don't apply to items already discounted.
-   **First-order Only:** Logic to check user order history before applying.

## Assumptions

1.  **Cart Format:** The API assumes the cart is passed in the request body as `{ "cart": { "items": [...] } }`.
2.  **Product Metadata:** Since there is no `products` table, the API relies on the `price` provided in the request body. If a BxGy "get" product is not in the cart, we cannot calculate its discount value as we don't know its price.
3.  **Currency:** All calculations assume a consistent currency (e.g., Rs. or USD) as provided in the price.
4.  **Hyphenated Types:** The API accepts both hyphenated and underscored coupon types (e.g. `cart-wise` or `cart_wise`). The controller normalizes hyphens to underscores before validation and persistence.

## Limitations

-   **Pricing Trust:** The API trusts the `price` sent in the request. In a real system, prices would be fetched from a secure database to prevent "price spoofing" by clients.
-   **BxGy New Items:** If a BxGy coupon grants a free item that isn't already in the cart, the system currently skips it because it doesn't know the price. A real system would have a `Product` catalog to lookup.
-   **Concurrency:** Does not handle race conditions for limited-usage coupons (requires DB-level locking).

## API Endpoints Summary

-   `GET /api/v1/coupons` - List all coupons
-   `POST /api/v1/coupons` - Create a coupon
-   `POST /api/v1/applicable-coupons` - List all valid coupons for a cart
-   `POST /api/v1/apply-coupon/{id}` - Apply a specific coupon and return the discounted cart
