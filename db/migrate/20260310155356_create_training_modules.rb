# frozen_string_literal: true

class CreateTrainingModules < ActiveRecord::Migration[8.0]
  def change
    create_table :training_modules do |t|
      t.string :title
      t.string :description

      t.timestamps
    end
  end
end
