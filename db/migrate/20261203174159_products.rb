class Products < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name
      t.integer :price, null: false
      t.integer :stock, default: 0

      t.timestamps
    end
  end
end
