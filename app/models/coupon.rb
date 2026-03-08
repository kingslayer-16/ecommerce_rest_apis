class Coupon < ApplicationRecord
  COUPON_TYPES = %w[cart_wise product_wise bxgy].freeze

  scope :active, -> { where("expires_at IS NULL OR expires_at > ?", Time.current) }

  validates :coupon_type, presence: true, inclusion: { in: COUPON_TYPES }
  validates :details, presence: true

  validate :validate_details_structure

  private

  def validate_details_structure
    return if coupon_type.blank? || details.blank?

    case coupon_type
    when "cart_wise"
      validate_cart_wise_details
    when "product_wise"
      validate_product_wise_details
    when "bxgy"
      validate_bxgy_details
    end
  end

  def validate_cart_wise_details
    unless details["threshold"].is_a?(Numeric) && details["threshold"] > 0
      errors.add(:details, "must include a positive 'threshold'")
    end

    unless details["discount"].is_a?(Numeric) && details["discount"] > 0
      errors.add(:details, "must include a positive 'discount'")
    end
  end

  def validate_product_wise_details
    unless details["product_id"].present?
      errors.add(:details, "must include 'product_id'")
    end

    unless details["discount"].is_a?(Numeric) && details["discount"] > 0
      errors.add(:details, "must include a positive 'discount'")
    end
  end

  def validate_bxgy_details
    unless details["buy_products"].is_a?(Array) && details["buy_products"].any?
      errors.add(:details, "must include a non-empty 'buy_products' array")
    end

    unless details["get_products"].is_a?(Array) && details["get_products"].any?
      errors.add(:details, "must include a non-empty 'get_products' array")
    end

    unless details["repetition_limit"].is_a?(Integer) && details["repetition_limit"] > 0
      errors.add(:details, "must include a positive integer 'repetition_limit'")
    end
  end
end
