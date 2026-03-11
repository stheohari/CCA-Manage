# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  deleted_at    :datetime
#  supplier_code :string
#  supplier_name :string
#  trusted       :boolean
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_deleted_at  (deleted_at)
#  index_suppliers_on_trusted     (trusted)
#
require 'rails_helper'

RSpec.describe Supplier, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
