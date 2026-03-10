class CreateBudgetData < ActiveRecord::Migration[8.0]
  def change
    create_table :budget_data do |t|
      t.decimal :budget
      t.timestamps
    end
  end
end
