module Api
  module V1
    class CouponsController < ApplicationController
      skip_forgery_protection

      before_action :set_coupon, only: [ :show, :update, :destroy, :apply_coupon ]

      # GET /api/v1/coupons
      def index
        coupons = Coupon.all
        render json: { coupons: coupons }, status: :ok
      end

      # GET /api/v1/coupons/:id
      def show
        render json: { coupon: @coupon }, status: :ok
      end

      # POST /api/v1/coupons
      def create
        coupon = Coupon.new(coupon_params)

        if coupon.save
          render json: { coupon: coupon }, status: :created
        else
          render json: { errors: coupon.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # PUT /api/v1/coupons/:id
      def update
        if @coupon.update(coupon_params)
          render json: { coupon: @coupon }, status: :ok
        else
          render json: { errors: @coupon.errors.full_messages }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/coupons/:id
      def destroy
        @coupon.destroy
        render json: { message: "Coupon deleted successfully" }, status: :ok
      end

      # POST /api/v1/applicable-coupons
      def applicable_coupons
        cart = params[:cart]

        unless cart.present? && cart["items"].is_a?(Array)
          return render json: { error: "Invalid cart format. Expected { cart: { items: [...] } }" }, status: :unprocessable_entity
        end

        applicable = Coupon.active.filter_map do |coupon|
          strategy = Coupons::StrategyResolver.resolve(coupon)
          next unless strategy.applicable?(cart)

          {
            coupon_id: coupon.id,
            type: coupon.coupon_type,
            discount: strategy.calculate_discount(cart)
          }
        end

        render json: { applicable_coupons: applicable }, status: :ok
      end

      # POST /api/v1/apply-coupon/:id
      def apply_coupon
        cart = params[:cart]

        unless cart.present? && cart["items"].is_a?(Array)
          return render json: { error: "Invalid cart format. Expected { cart: { items: [...] } }" }, status: :unprocessable_entity
        end

        strategy = Coupons::StrategyResolver.resolve(@coupon)

        unless strategy.applicable?(cart)
          return render json: { error: "Coupon is not applicable to this cart" }, status: :unprocessable_entity
        end

        if @coupon.expires_at.present? && @coupon.expires_at < Time.current
          return render json: { error: "Coupon has expired" }, status: :gone
        end

        result = strategy.apply(cart)
        render json: result, status: :ok
      end

      private

      def set_coupon
        @coupon = Coupon.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Coupon not found" }, status: :not_found
      end

      def coupon_params
        # Accept "type" (spec) or "coupon_type"; store as coupon_type to avoid Rails STI reserved column
        permitted = params.permit(:type, :coupon_type, details: {})
        raw_type = permitted[:type].presence || permitted[:coupon_type].presence
        if raw_type.present?
          permitted[:coupon_type] = raw_type.to_s.tr("-", "_")
        end
        permitted.delete(:type)
        permitted
      end
    end
  end
end
