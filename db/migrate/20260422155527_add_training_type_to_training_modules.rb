# frozen_string_literal: true

class AddTrainingTypeToTrainingModules < ActiveRecord::Migration[8.0]
  def change
    add_column :training_modules, :training_type, :string, null: false
    add_index :training_modules, :training_type
  end
end
