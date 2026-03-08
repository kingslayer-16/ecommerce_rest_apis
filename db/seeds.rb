# Clear existing coupons
Coupon.destroy_all

puts "Seeding coupons..."

# Cart-wise coupon: 10% off on carts over Rs. 100
Coupon.create!(
  coupon_type: "cart_wise",
  details: {
    "threshold" => 100,
    "discount" => 10
  }
)

# Product-wise coupon: 20% off on Product 1
Coupon.create!(
  coupon_type: "product_wise",
  details: {
    "product_id" => 1,
    "discount" => 20
  }
)

# BxGy coupon: Buy 3 of Product 1 or 2, Get 1 of Product 3 Free (Limit 2)
Coupon.create!(
  coupon_type: "bxgy",
  details: {
    "buy_products" => [
      { "product_id" => 1, "quantity" => 3 },
      { "product_id" => 2, "quantity" => 3 }
    ],
    "get_products" => [
      { "product_id" => 3, "quantity" => 1 }
    ],
    "repetition_limit" => 2
  }
)

puts "Seeded #{Coupon.count} coupon(s)."
