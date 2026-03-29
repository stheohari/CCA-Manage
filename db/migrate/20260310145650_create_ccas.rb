# frozen_string_literal: true

class CreateCcas < ActiveRecord::Migration[8.0]
  def change
    create_table :ccas do |t|
      t.string :title
      t.string :description
      t.string :risk_assessment_url
      t.timestamp :removed_at, null: true
      t.timestamps
    end
    add_index :ccas, :removed_at
  end
end
