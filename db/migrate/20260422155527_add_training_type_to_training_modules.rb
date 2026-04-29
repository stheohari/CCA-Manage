# frozen_string_literal: true

class AddTrainingTypeToTrainingModules < ActiveRecord::Migration[8.0]
  def change
    add_column :training_modules, :training_type, :string

    reversible do |dir|
      dir.up do
        execute <<~SQL
          UPDATE training_modules SET training_type =
            CASE
              WHEN LOWER(title) LIKE '%finance%' THEN 'finance'
              WHEN LOWER(title) LIKE '%safety%'  THEN 'safety'
              ELSE 'custom'
            END
          WHERE training_type IS NULL;
        SQL
      end
    end

    change_column_null :training_modules, :training_type, false
    add_index :training_modules, :training_type
  end
end
