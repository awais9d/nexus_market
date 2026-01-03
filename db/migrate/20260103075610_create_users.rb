class CreateUsers < ActiveRecord::Migration[7.0]
  def change
    create_table :users do |t|
      t.string :email
      t.string :password_digest
      t.integer :role
      t.references :tenant, foreign_key: true, null: true


      t.timestamps
    end
  end
end
