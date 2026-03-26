# frozen_string_literal: true

class DropCurrency < ActiveRecord::Migration[8.0]
  def change
    remove_column :items, :currency, :string
  end
end
