# frozen_string_literal: true

class CreatePurchases < ActiveRecord::Migration[8.0]
  def change
    create_table :purchases do |t|
      t.string :brief_description
      t.string :purpose
      t.string :risk_assessment_url, null: true
      t.string :technical_file_url, null: true
      t.timestamps
    end
  end
end
