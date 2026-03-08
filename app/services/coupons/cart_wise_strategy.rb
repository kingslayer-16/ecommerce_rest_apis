module Coupons
  class CartWiseStrategy < BaseStrategy
    # Cart-wise coupon is applicable if the cart total exceeds the threshold
    def applicable?(cart)
      cart_total(cart) > details["threshold"]
    end

    # Discount is a percentage of the entire cart total
    def calculate_discount(cart)
      return 0 unless applicable?(cart)

      (cart_total(cart) * details["discount"] / 100.0).round(2)
    end

    # Apply discount to the cart — cart-wise discount is spread across the whole cart,
    # not per-item, so individual items show 0 discount
    def apply(cart)
      return nil unless applicable?(cart)

      discount = calculate_discount(cart)
      total = cart_total(cart)

      updated_items = cart["items"].map do |item|
        {
          product_id: item["product_id"],
          quantity: item["quantity"],
          price: item["price"],
          total_discount: 0
        }
      end

      {
        updated_cart: {
          items: updated_items,
          total_price: total,
          total_discount: discount,
          final_price: (total - discount).round(2)
        }
      }
    end
  end
end
