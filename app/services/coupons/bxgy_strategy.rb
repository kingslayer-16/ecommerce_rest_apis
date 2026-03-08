module Coupons
  class BxGyStrategy < BaseStrategy
    # BxGy is applicable if at least one "buy" threshold is met
    # AND we can determine the price of at least one "get" product from the cart
    def applicable?(cart)
      calculate_potential_applications(cart) > 0 && products_gettable?(cart)
    end

    # Discount = (Number of Applications) * (Get Product Quantity) * (Get Product Price)
    def calculate_discount(cart)
      return 0 unless applicable?(cart)

      applications = [calculate_potential_applications(cart), details["repetition_limit"] || 1].min
      
      discount = 0
      details["get_products"].each do |get_item|
        cart_item = find_item_in_cart(cart, get_item["product_id"])
        if cart_item
          discount += applications * get_item["quantity"] * cart_item["price"]
        end
      end
      
      discount.round(2)
    end

    # BxGy applies by ADDING free items to the cart or increasing their quantity
    def apply(cart)
      return nil unless applicable?(cart)

      applications = [calculate_potential_applications(cart), details["repetition_limit"] || 1].min
      
      # Track which products get extra free quantities
      extra_quantities = {}
      details["get_products"].each do |get_item|
        extra_quantities[get_item["product_id"]] = applications * get_item["quantity"]
      end

      updated_items = cart["items"].map do |item|
        pid = item["product_id"]
        extra_qty = extra_quantities.delete(pid) || 0 # delete so we know what's left
        
        item_discount = 0
        if extra_qty > 0
          # Discount for this specific item is the price of the extra free units
          item_discount = (extra_qty * item["price"]).round(2)
        end

        {
          product_id: pid,
          quantity: item["quantity"] + extra_qty,
          price: item["price"],
          total_discount: item_discount
        }
      end

      # If any "get" products weren't in the cart, we can't add them because we don't have prices
      # (Documented as a limitation)

      actual_total_price = updated_items.sum { |i| i[:quantity] * i[:price] }
      total_discount = updated_items.sum { |i| i[:total_discount] }

      {
        updated_cart: {
          items: updated_items,
          total_price: actual_total_price,
          total_discount: total_discount,
          final_price: (actual_total_price - total_discount).round(2)
        }
      }
    end

    private

    def calculate_potential_applications(cart)
      total_apps = 0
      details["buy_products"].each do |buy_item|
        cart_item = find_item_in_cart(cart, buy_item["product_id"])
        if cart_item
          total_apps += (cart_item["quantity"] / buy_item["quantity"]).to_i
        end
      end
      total_apps
    end

    def products_gettable?(cart)
      # We must have at least one "get" product in the cart to know its price
      details["get_products"].any? { |get_item| find_item_in_cart(cart, get_item["product_id"]) }
    end

    def find_item_in_cart(cart, product_id)
      cart["items"].find { |item| item["product_id"] == product_id }
    end
  end
end
