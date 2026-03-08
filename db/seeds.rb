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

puts "Seeded #{Coupon.count} coupon(s)."
