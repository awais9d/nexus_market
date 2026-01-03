class CreateProducts < ActiveRecord::Migration[7.0]
  def change
    create_table :products do |t|
      t.references :tenant, null: false, foreign_key: true
      t.string :name
      t.integer :price_cents
      t.integer :stock_quantity

      t.timestamps
    end
  end
end
