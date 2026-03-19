class SuppliersController < ApplicationController

  def complete
    search_string = params[:search_string]
    rows = Supplier.search_name(search_string)
    render json: rows
  end
end