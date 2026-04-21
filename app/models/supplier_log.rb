# frozen_string_literal: true

# == Schema Information
#
# Table name: supplier_logs
#
#  id            :bigint           not null, primary key
#  field_changed :string           not null
#  new_value     :string           not null
#  old_value     :string           not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#  creator_id    :bigint           not null
#  supplier_id   :bigint           not null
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

# Audit log for changes to supplier fields. Created automatically by the
# LogChanges concern whenever a supplier is updated.
# Records the field changed, old value, new value, and who made the change.

class SupplierLog < ApplicationRecord
  belongs_to :supplier
  belongs_to :creator, class_name: 'User'
end
