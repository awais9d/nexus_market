class CreatePlatformLedgers < ActiveRecord::Migration[7.0]
  def change
    create_table :platform_ledgers do |t|
      t.references :order, null: false, foreign_key: true
      t.references :tenant, null: false, foreign_key: true
      t.integer :gross_amount_cents
      t.integer :platform_fee_cents

      t.timestamps
    end
  end
end
