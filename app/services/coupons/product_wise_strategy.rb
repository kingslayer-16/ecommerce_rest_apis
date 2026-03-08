module Coupons
  class ProductWiseStrategy < BaseStrategy
    # Product-wise coupon is applicable if the target product is in the cart
    def applicable?(cart)
      target_product_id = details["product_id"]
      cart["items"].any? { |item| item["product_id"] == target_product_id }
    end

    # Discount is a percentage off the target product's total price (price * quantity)
    def calculate_discount(cart)
      return 0 unless applicable?(cart)

      target_item = find_target_item(cart)
      item_total = target_item["quantity"] * target_item["price"]
      (item_total * details["discount"] / 100.0).round(2)
    end

    # Apply discount — only the target product gets the discount, others stay unchanged
    def apply(cart)
      return nil unless applicable?(cart)

      total = cart_total(cart)
      total_discount = 0

      updated_items = cart["items"].map do |item|
        if item["product_id"] == details["product_id"]
          item_total = item["quantity"] * item["price"]
          discount = (item_total * details["discount"] / 100.0).round(2)
          total_discount += discount

          {
            product_id: item["product_id"],
            quantity: item["quantity"],
            price: item["price"],
            total_discount: discount
          }
        else
          {
            product_id: item["product_id"],
            quantity: item["quantity"],
            price: item["price"],
            total_discount: 0
          }
        end
      end

      {
        updated_cart: {
          items: updated_items,
          total_price: total,
          total_discount: total_discount,
          final_price: (total - total_discount).round(2)
        }
      }
    end

    private

    def find_target_item(cart)
      cart["items"].find { |item| item["product_id"] == details["product_id"] }
    end
  end
end
