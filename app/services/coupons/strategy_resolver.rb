module Coupons
  class StrategyResolver
    STRATEGY_MAP = {
      "cart_wise" => Coupons::CartWiseStrategy,
      "product_wise" => Coupons::ProductWiseStrategy,
      "bxgy" => Coupons::BxGyStrategy
    }.freeze

    def self.resolve(coupon)
      strategy_class = STRATEGY_MAP[coupon.coupon_type]

      unless strategy_class
        raise ArgumentError, "Unknown coupon type: #{coupon.coupon_type}"
      end

      strategy_class.new(coupon)
    end
  end
end
