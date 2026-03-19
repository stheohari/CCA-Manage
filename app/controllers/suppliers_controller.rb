class SuppliersController < ApplicationController

  def complete
    search_string = params[:search_string]
    if search_string == nil
      search_string = ""
    end
    rows = Supplier.search_name(search_string)
    render json: rows
  end
end