module Api
  module V1
    class CouponsController < ApplicationController
      skip_forgery_protection

      before_action :set_coupon, only: [ :show, :update, :destroy ]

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

      private

      def set_coupon
        @coupon = Coupon.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Coupon not found" }, status: :not_found
      end

      def coupon_params
        params.permit(:coupon_type, details: {})
      end
    end
  end
end
