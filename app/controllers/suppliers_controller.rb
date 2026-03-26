class SuppliersController < ApplicationController

  def complete
    search_string = params[:search_string].to_s ? CGI.escape_uri_component(params[:search_string].to_s) : ""
    num_rows = params[:num_rows].to_i > 0 ? params[:num_rows].to_i : 10

    puts search_string, num_rows
    rows = Supplier.search_name(search_string, num_rows)
    render json: rows
  end
end
