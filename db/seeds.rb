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

puts "Seeded #{Coupon.count} coupon(s)."
