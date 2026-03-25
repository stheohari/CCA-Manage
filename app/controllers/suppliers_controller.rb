# frozen_string_literal: true

class SuppliersController < ApplicationController
  def complete
    search_string = params[:search_string]
    search_string = '' if search_string.nil?
    rows = Supplier.search_name(search_string)
    render json: rows
  end
end
