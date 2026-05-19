# frozen_string_literal: true
# A supplier (vendor) that students can select when submitting purchase requests.
# Trusted suppliers are imported via CSV from the university's SAP system (~18,000 entries).
# Non-trusted suppliers are created during purchase submission with a justification reason.
# Uses soft-delete (discarded_at). Changes tracked via SupplierLog.
# Supplier codes are unique; names can be duplicated (e.g. same company, different regions).
# == Schema Information
#
# Table name: suppliers
#
#  id            :bigint           not null, primary key
#  comment       :string
#  discarded_at  :datetime
#  supplier_code :string           not null
#  supplier_name :string           not null
#  trusted       :boolean          not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_suppliers_on_lower_supplier_code_prefix  (lower((supplier_code)::text) text_pattern_ops)
#  index_suppliers_on_lower_supplier_name_prefix  (lower((supplier_name)::text) text_pattern_ops)
#  index_suppliers_on_supplier_code               (supplier_code) UNIQUE
#  index_suppliers_on_supplier_name_trgm          (supplier_name) USING gin
#  index_suppliers_on_trusted                     (trusted)
#
class Supplier < ApplicationRecord
  include LogChanges

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  has_many :purchases
  has_many :supplier_logs

  validates :supplier_name, presence: true
  validates :supplier_code, presence: true, uniqueness: true
  validates :trusted, inclusion: { in: [true, false] }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  def destroy
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  def destroy!
    run_callbacks(:destroy) do
      update_columns(discarded_at: Time.current)
    end
  end

  # Looks up active supplier by prefix of supplier_name or supplier_code.
  # Powers the autocomplete on the purchase form (REQ-10).
  # Limited to `rows` results; sanitises the input first.
  #
  # @param name [String] the user's typed search prefix
  # @param rows [Integer] how many results to return
  # @return [ActiveRecord::Relation<Supplier>] matching active suppliers
  def self.search_name(name, rows)
    safe_name = sanitize_sql_like(name.to_s.strip)
    return [] if safe_name.blank?

    lower_prefix = "#{safe_name.downcase}%"

    Supplier
      .active
      .select(:id, :supplier_name, :supplier_code, :trusted, :comment)
      .where('LOWER(supplier_name) LIKE ? OR LOWER(supplier_code) LIKE ?', lower_prefix, lower_prefix)
      .limit(rows)
  end

  # The most recently updated purchase that used this supplier (REQ-10D).
  # Shown on the supplier detail view to indicate recency of use.
  # Returns nil if no purchase has ever used this supplier.
  #
  # @return [Purchase, nil] the most recent purchase, or nil
  def last_used
    purchases.order(updated_at: :desc).first
  end

  ransacker :supplier_created_at_date, type: :date do
    Arel.sql('suppliers.created_at::date')
  end

  # Searchable attributes of the suppliers table
  def self.ransackable_attributes(_auth_object = nil)
    %w[supplier_code supplier_name trusted supplier_created_at_date]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[]
  end


  # NOTE ---- By default, as we are using activerecord-import for bulk importing suppliers
  # these callbacks will not be run when mass importing
  # I believe this is good behaviour anyway as it would get messy and slow with thousands of suppliers
  # so I don't strive to change it
  #
  # Should you want to, it is possible though will get messy as the objects are not stored in-memory
  # like normal for AR-import
  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Supplier was created",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {supplier: self.supplier_name}},
      effects: {supplier: self.id},
      data: {comment: self.comment}.compact_blank,
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Supplier was deleted",
      actor_name: Current.user&.username || "System",
      actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
      actor_id: Current.user&.id,
      action: "DELETE",
      importance: "MEDIUM",
      associated: {primary: {supplier: self.supplier_name}},
      effects: {supplier: self.id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_trusted?
      old_trusted, new_trusted = saved_change_to_trusted
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Supplier's trusted status was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "MEDIUM",
        associated: {primary: {supplier: self.supplier_name}},
        effects: {supplier: self.id},
        data: {trusted: {from: old_trusted, to: new_trusted}},
        )
    end
    if saved_change_to_supplier_name?
      old_name, new_name = saved_change_to_supplier_name
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Supplier name was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {supplier: self.supplier_code}},
        effects: {supplier: self.id},
        data: {name: {from: old_name, to: new_name}},
        )
    end
    if saved_change_to_comment?
      old_comment, new_comment = saved_change_to_comment
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Supplier's comment was changed",
        actor_name: Current.user&.username || "System",
        actor_type: Current.user&.active_staff_accesses&.first&.role || "SYSTEM",
        actor_id: Current.user&.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {supplier: self.supplier_name}},
        effects: {supplier: self.id},
        data: {name: {from: old_comment, to: new_comment}},
        )
    end
  end

end
