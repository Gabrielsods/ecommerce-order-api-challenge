class Products < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name
      t.decimal :price, null: false, precision: 10, scale: 2
      t.integer :stock, default: 0

      t.timestamps
    end
  end
end
