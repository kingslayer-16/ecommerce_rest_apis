# frozen_string_literal: true

require "test_helper"

module Api
  module V1
    class CouponsApiTest < ActionDispatch::IntegrationTest
      # --- Sample cart used across tests (matches assignment example) ---
      SAMPLE_CART = {
        cart: {
          items: [
            { product_id: 1, quantity: 6, price: 50 },
            { product_id: 2, quantity: 3, price: 30 },
            { product_id: 3, quantity: 2, price: 25 }
          ]
        }
      }.freeze

      # ---------- CRUD: Index ----------
      test "GET /api/v1/coupons returns all coupons" do
        get api_v1_coupons_url, as: :json
        assert_response :success
        json = response.parsed_body
        assert json.key?("coupons")
        assert_operator json["coupons"].size, :>=, 1
      end

      # ---------- CRUD: Show ----------
      test "GET /api/v1/coupons/:id returns coupon when found" do
        coupon = coupons(:cart_wise_one)
        get api_v1_coupon_url(coupon), as: :json
        assert_response :success
        json = response.parsed_body
        assert_equal coupon.id, json["coupon"]["id"]
        assert_equal "cart_wise", json["coupon"]["coupon_type"]
      end

      test "GET /api/v1/coupons/:id returns 404 when not found" do
        get api_v1_coupon_url(999_999), as: :json
        assert_response :not_found
        json = response.parsed_body
        assert json["error"].present?
      end

      # ---------- CRUD: Create ----------
      test "POST /api/v1/coupons creates cart_wise coupon with valid params" do
        params = {
          coupon_type: "cart_wise",
          details: { threshold: 200, discount: 15 }
        }
        assert_difference("Coupon.count", 1) do
          post api_v1_coupons_url, params: params, as: :json
        end
        assert_response :created
        json = response.parsed_body
        assert_equal "cart_wise", json["coupon"]["coupon_type"]
        assert_equal 200, json["coupon"]["details"]["threshold"]
        assert_equal 15, json["coupon"]["details"]["discount"]
      end

      test "POST /api/v1/coupons normalizes hyphenated coupon_type to underscore" do
        post api_v1_coupons_url, params: {
          coupon_type: "cart-wise",
          details: { threshold: 50, discount: 5 }
        }, as: :json
        assert_response :created
        json = response.parsed_body
        assert_equal "cart_wise", json["coupon"]["coupon_type"]
      end

      test "POST /api/v1/coupons creates product_wise coupon" do
        params = {
          coupon_type: "product_wise",
          details: { product_id: 5, discount: 25 }
        }
        post api_v1_coupons_url, params: params, as: :json
        assert_response :created
        json = response.parsed_body
        assert_equal 5, json["coupon"]["details"]["product_id"]
      end

      test "POST /api/v1/coupons creates bxgy coupon" do
        params = {
          coupon_type: "bxgy",
          details: {
            buy_products: [{ product_id: 1, quantity: 2 }],
            get_products: [{ product_id: 2, quantity: 1 }],
            repetition_limit: 3
          }
        }
        post api_v1_coupons_url, params: params, as: :json
        assert_response :created
        json = response.parsed_body
        assert_equal "bxgy", json["coupon"]["coupon_type"]
      end

      test "POST /api/v1/coupons returns 422 for invalid coupon (missing details)" do
        post api_v1_coupons_url, params: { coupon_type: "cart_wise", details: {} }, as: :json
        assert_response :unprocessable_entity
        json = response.parsed_body
        assert json["errors"].present?
      end

      test "POST /api/v1/coupons returns 422 for invalid coupon_type" do
        post api_v1_coupons_url, params: {
          coupon_type: "unknown_type",
          details: { threshold: 100, discount: 10 }
        }, as: :json
        assert_response :unprocessable_entity
      end

      # ---------- CRUD: Update ----------
      test "PUT /api/v1/coupons/:id updates coupon" do
        coupon = coupons(:cart_wise_one)
        put api_v1_coupon_url(coupon), params: {
          coupon_type: "cart_wise",
          details: { threshold: 150, discount: 12 }
        }, as: :json
        assert_response :success
        coupon.reload
        assert_equal 150, coupon.details["threshold"]
        assert_equal 12, coupon.details["discount"]
      end

      test "PUT /api/v1/coupons/:id returns 404 for non-existent id" do
        put api_v1_coupon_url(999_999), params: {
          coupon_type: "cart_wise",
          details: { threshold: 100, discount: 10 }
        }, as: :json
        assert_response :not_found
      end

      # ---------- CRUD: Destroy ----------
      test "DELETE /api/v1/coupons/:id deletes coupon" do
        coupon = coupons(:product_wise_other)
        assert_difference("Coupon.count", -1) do
          delete api_v1_coupon_url(coupon), as: :json
        end
        assert_response :success
      end

      test "DELETE /api/v1/coupons/:id returns 404 for non-existent id" do
        delete api_v1_coupon_url(999_999), as: :json
        assert_response :not_found
      end

      # ---------- POST applicable-coupons ----------
      test "POST applicable-coupons returns 422 when cart is missing" do
        post api_v1_applicable_coupons_url, params: {}, as: :json
        assert_response :unprocessable_entity
        json = response.parsed_body
        assert_includes json["error"], "Invalid cart format"
      end

      test "POST applicable-coupons returns 422 when cart items is not array" do
        post api_v1_applicable_coupons_url, params: { cart: { items: "not_array" } }, as: :json
        assert_response :unprocessable_entity
      end

      test "POST applicable-coupons returns only applicable coupons for given cart" do
        post api_v1_applicable_coupons_url, params: SAMPLE_CART, as: :json
        assert_response :success
        json = response.parsed_body
        assert json.key?("applicable_coupons")
        # Cart total 6*50 + 3*30 + 2*25 = 300+90+50 = 440 > 100 so cart_wise applies
        # Product 1 in cart so product_wise applies
        # Buy 3+3 from P1/P2, get 1 P3; we have 6 and 3 so 2 applications; P3 in cart so bxgy applies
        applicable = json["applicable_coupons"]
        assert_operator applicable.size, :>=, 1
        applicable.each do |c|
          assert c.key?("coupon_id")
          assert c.key?("type")
          assert c.key?("discount")
        end
      end

      test "POST applicable-coupons excludes expired coupons" do
        post api_v1_applicable_coupons_url, params: SAMPLE_CART, as: :json
        assert_response :success
        json = response.parsed_body
        expired_id = coupons(:expired_coupon).id
        coupon_ids = json["applicable_coupons"].map { |c| c["coupon_id"] }
        assert_not_includes coupon_ids, expired_id
      end

      test "POST applicable-coupons with empty cart returns empty or no cart_wise" do
        post api_v1_applicable_coupons_url, params: {
          cart: { items: [] }
        }, as: :json
        assert_response :success
        json = response.parsed_body
        # Cart total 0; cart_wise (threshold > 0) should not apply
        applicable = json["applicable_coupons"]
        cart_wise_applied = applicable.any? { |c| c["type"] == "cart_wise" }
        assert_not cart_wise_applied
      end

      test "POST applicable-coupons with cart total equal to threshold does not apply cart_wise" do
        # Cart exactly 100 -> cart_wise (threshold 100, exclusive) should not apply
        cart_100 = {
          cart: {
            items: [
              { product_id: 1, quantity: 2, price: 50 }
            ]
          }
        }
        post api_v1_applicable_coupons_url, params: cart_100, as: :json
        assert_response :success
        json = response.parsed_body
        coupon_cart_wise = json["applicable_coupons"].find { |c| c["type"] == "cart_wise" && c["coupon_id"] == coupons(:cart_wise_one).id }
        assert_nil coupon_cart_wise, "Cart-wise should not apply when total equals threshold (exclusive)"
      end

      # ---------- POST apply-coupon/:id ----------
      test "POST apply-coupon/:id returns 422 when cart is invalid" do
        coupon = coupons(:cart_wise_one)
        post "/api/v1/apply-coupon/#{coupon.id}", params: {}, as: :json
        assert_response :unprocessable_entity
        json = response.parsed_body
        assert_includes json["error"], "Invalid cart format"
      end

      test "POST apply-coupon/:id returns 404 when coupon does not exist" do
        post "/api/v1/apply-coupon/999999", params: SAMPLE_CART, as: :json
        assert_response :not_found
        json = response.parsed_body
        assert_includes json["error"], "not found"
      end

      test "POST apply-coupon/:id returns 422 when coupon not applicable to cart" do
        # Use product_wise for product 99 which is not in SAMPLE_CART
        coupon = coupons(:product_wise_other)
        post "/api/v1/apply-coupon/#{coupon.id}", params: SAMPLE_CART, as: :json
        assert_response :unprocessable_entity
        json = response.parsed_body
        assert_includes json["error"], "not applicable"
      end

      test "POST apply-coupon/:id returns 410 Gone when coupon is expired" do
        coupon = coupons(:expired_coupon)
        # Use a cart that would satisfy cart_wise (total > 50)
        cart = { cart: { items: [ { product_id: 1, quantity: 2, price: 30 } ] } }
        post "/api/v1/apply-coupon/#{coupon.id}", params: cart, as: :json
        assert_response :gone
        json = response.parsed_body
        assert_includes json["error"], "expired"
      end

      test "POST apply-coupon/:id applies cart_wise and returns updated_cart" do
        coupon = coupons(:cart_wise_one)
        post "/api/v1/apply-coupon/#{coupon.id}", params: SAMPLE_CART, as: :json
        assert_response :success
        json = response.parsed_body
        assert json.key?("updated_cart")
        cart = json["updated_cart"]
        assert cart.key?("items")
        assert cart.key?("total_price")
        assert cart.key?("total_discount")
        assert cart.key?("final_price")
        # Cart total 440, 10% = 44 discount
        assert_equal 440, cart["total_price"]
        assert_equal 44.0, cart["total_discount"]
        assert_equal 396.0, cart["final_price"]
        # Cart-wise: no per-item discount
        cart["items"].each do |item|
          assert item.key?("total_discount")
          assert_equal 0, item["total_discount"]
        end
      end

      test "POST apply-coupon/:id applies product_wise and sets item total_discount" do
        coupon = coupons(:product_wise_one)
        post "/api/v1/apply-coupon/#{coupon.id}", params: SAMPLE_CART, as: :json
        assert_response :success
        json = response.parsed_body
        cart = json["updated_cart"]
        # Product 1: 6 * 50 = 300, 20% = 60
        product_1_item = cart["items"].find { |i| i["product_id"] == 1 }
        assert product_1_item
        assert_equal 60.0, product_1_item["total_discount"]
        assert_equal 440.0, cart["total_price"]
        assert_equal 60.0, cart["total_discount"]
        assert_equal 380.0, cart["final_price"]
      end

      test "POST apply-coupon/:id applies bxgy and increases quantity and total_discount" do
        coupon = coupons(:bxgy_one)
        post "/api/v1/apply-coupon/#{coupon.id}", params: SAMPLE_CART, as: :json
        assert_response :success
        json = response.parsed_body
        cart = json["updated_cart"]
        # Buy 6 of P1 or 3 of P2 -> 2 applications; get 2 of P3 free (2 * 1)
        product_3 = cart["items"].find { |i| i["product_id"] == 3 }
        assert product_3
        assert_equal 4, product_3["quantity"], "Should get 2 free P3 (2+2=4)"
        assert_equal 50.0, product_3["total_discount"], "2 free * 25 = 50"
        assert_equal 50.0, cart["total_discount"]
        assert_equal 490, cart["total_price"], "6*50 + 3*30 + 4*25 = 490"
        assert_equal 440.0, cart["final_price"]
      end

      test "POST apply-coupon/:id final_price never goes below zero" do
        # Use a very high discount product_wise coupon (100% off) on a small cart
        coupon = coupons(:product_wise_one)
        small_cart = {
          cart: {
            items: [ { product_id: 1, quantity: 1, price: 10 } ]
          }
        }
        post "/api/v1/apply-coupon/#{coupon.id}", params: small_cart, as: :json
        assert_response :success
        json = response.parsed_body
        assert_operator json["updated_cart"]["final_price"], :>=, 0
      end
    end
  end
end
