class Products < ActiveRecord::Migration[8.1]
  def change
    create_table :products do |t|
      t.string :name
      t.integer :price, null: false
      t.integer :stock

      t.timestamps
    end
  end
end
