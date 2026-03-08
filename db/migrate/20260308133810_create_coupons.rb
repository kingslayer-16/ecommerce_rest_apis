class CreateCoupons < ActiveRecord::Migration[8.0]
  def change
    create_table :coupons do |t|
      t.string :coupon_type, null: false
      t.jsonb :details, null: false, default: {}
      t.datetime :expires_at

      t.timestamps
    end

    add_index :coupons, :coupon_type
  end
end
