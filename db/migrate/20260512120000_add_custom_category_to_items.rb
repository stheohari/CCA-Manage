class AddCustomCategoryToItems < ActiveRecord::Migration[8.0]
  def change
    add_column :items, :custom_category, :string
  end
end
