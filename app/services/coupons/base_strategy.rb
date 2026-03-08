module Coupons
  class BaseStrategy
    def initialize(coupon)
      @coupon = coupon
      @details = coupon.details
    end

    # Check if this coupon can be applied to the given cart
    def applicable?(cart)
      raise NotImplementedError, "#{self.class} must implement #applicable?"
    end

    # Calculate the discount amount for this coupon on the given cart
    def calculate_discount(cart)
      raise NotImplementedError, "#{self.class} must implement #calculate_discount"
    end

    # Apply the coupon to the cart and return the updated cart with discounts
    def apply(cart)
      raise NotImplementedError, "#{self.class} must implement #apply"
    end

    private

    attr_reader :coupon, :details

    def cart_total(cart)
      cart["items"].sum { |item| item["quantity"] * item["price"] }
    end
  end
end
