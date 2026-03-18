class CreateSuppliers < ActiveRecord::Migration[8.0]
  def change
    create_table :suppliers do |t|
      t.string :supplier_name
      t.string :supplier_code
      t.boolean :trusted
      t.timestamp :deleted_at, null: true

      t.timestamps
    end
    add_index :suppliers, :supplier_code, unique: true
    add_index :suppliers, :deleted_at
    add_index :suppliers, :trusted
  end
end
