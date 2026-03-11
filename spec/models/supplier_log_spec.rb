# == Schema Information
#
# Table name: supplier_logs
#
#  id            :bigint           not null, primary key
#  field_changed :string
#  new_value     :string
#  old_value     :string
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :bigint
#  supplier_id   :bigint
#
# Indexes
#
#  index_supplier_logs_on_creator_id   (creator_id)
#  index_supplier_logs_on_supplier_id  (supplier_id)
#
# Foreign Keys
#
#  fk_rails_...  (creator_id => users.id)
#  fk_rails_...  (supplier_id => suppliers.id)
#
require 'rails_helper'

RSpec.describe SupplierLog, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
