# frozen_string_literal: true

require "test_helper"

class CouponTest < ActiveSupport::TestCase
  # --- Presence & type validation ---
  test "validates coupon_type presence" do
    c = Coupon.new(coupon_type: nil, details: { "threshold" => 100, "discount" => 10 })
    assert_not c.valid?
    assert_includes c.errors[:coupon_type], "can't be blank"
  end

  test "validates details presence" do
    c = Coupon.new(coupon_type: "cart_wise", details: nil)
    assert_not c.valid?
    assert_includes c.errors[:details], "can't be blank"
  end

  test "rejects invalid coupon_type" do
    c = Coupon.new(coupon_type: "invalid_type", details: { "threshold" => 100, "discount" => 10 })
    assert_not c.valid?
    assert_includes c.errors[:coupon_type], "is not included in the list"
  end

  test "accepts valid coupon types" do
    %w[cart_wise product_wise bxgy].each do |type|
      c = build_coupon_for_type(type)
      c.coupon_type = type
      assert c.valid?, "Expected #{type} to be valid: #{c.errors.full_messages}"
    end
  end

  # --- Cart-wise details validation ---
  test "cart_wise requires positive numeric threshold" do
    c = Coupon.new(coupon_type: "cart_wise", details: { "discount" => 10 })
    assert_not c.valid?
    assert_includes c.errors[:details].join, "threshold"

    c.details = { "threshold" => 0, "discount" => 10 }
    assert_not c.valid?

    c.details = { "threshold" => -1, "discount" => 10 }
    assert_not c.valid?

    c.details = { "threshold" => 100, "discount" => 10 }
    assert c.valid?
  end

  test "cart_wise requires positive numeric discount" do
    c = Coupon.new(coupon_type: "cart_wise", details: { "threshold" => 100 })
    assert_not c.valid?
    assert_includes c.errors[:details].join, "discount"

    c.details = { "threshold" => 100, "discount" => 0 }
    assert_not c.valid?

    c.details = { "threshold" => 100, "discount" => 10 }
    assert c.valid?
  end

  # --- Product-wise details validation ---
  test "product_wise requires product_id" do
    c = Coupon.new(coupon_type: "product_wise", details: { "discount" => 20 })
    assert_not c.valid?
    assert_includes c.errors[:details].join, "product_id"
  end

  test "product_wise requires positive discount" do
    c = Coupon.new(coupon_type: "product_wise", details: { "product_id" => 1, "discount" => 0 })
    assert_not c.valid?
    c.details = { "product_id" => 1, "discount" => 20 }
    assert c.valid?
  end

  # --- BxGy details validation ---
  test "bxgy requires non-empty buy_products array" do
    c = Coupon.new(
      coupon_type: "bxgy",
      details: {
        "buy_products" => [],
        "get_products" => [{ "product_id" => 1, "quantity" => 1 }],
        "repetition_limit" => 1
      }
    )
    assert_not c.valid?
    assert_includes c.errors[:details].join, "buy_products"
  end

  test "bxgy requires non-empty get_products array" do
    c = Coupon.new(
      coupon_type: "bxgy",
      details: {
        "buy_products" => [{ "product_id" => 1, "quantity" => 2 }],
        "get_products" => [],
        "repetition_limit" => 1
      }
    )
    assert_not c.valid?
    assert_includes c.errors[:details].join, "get_products"
  end

  test "bxgy requires positive integer repetition_limit" do
    c = Coupon.new(
      coupon_type: "bxgy",
      details: {
        "buy_products" => [{ "product_id" => 1, "quantity" => 2 }],
        "get_products" => [{ "product_id" => 2, "quantity" => 1 }],
        "repetition_limit" => 0
      }
    )
    assert_not c.valid?
    assert_includes c.errors[:details].join, "repetition_limit"

    c.details["repetition_limit"] = 2
    assert c.valid?
  end

  # --- Scopes ---
  test "active scope excludes expired coupons" do
    active = coupons(:cart_wise_one)
    expired = coupons(:expired_coupon)
    assert_includes Coupon.active, active
    assert_not_includes Coupon.active, expired
  end

  private

  def build_coupon_for_type(type)
    case type
    when "cart_wise"
      Coupon.new(coupon_type: type, details: { "threshold" => 100, "discount" => 10 })
    when "product_wise"
      Coupon.new(coupon_type: type, details: { "product_id" => 1, "discount" => 20 })
    when "bxgy"
      Coupon.new(
        coupon_type: type,
        details: {
          "buy_products" => [{ "product_id" => 1, "quantity" => 2 }],
          "get_products" => [{ "product_id" => 2, "quantity" => 1 }],
          "repetition_limit" => 1
        }
      )
    else
      Coupon.new(coupon_type: type, details: {})
    end
  end
end
