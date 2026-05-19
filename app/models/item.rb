# A line item within a purchase request.
# Each purchase can have multiple items (no fixed limit).
# Total cost is calculated as quantity * unit_cost (* 1.2 if VAT not included).
#
# Items use soft-delete (discarded_at) to maintain audit trail.
# Changes are tracked via ItemLog through the LogChanges concern.
# == Schema Information
#
# Table name: items
#
#  id           :bigint           not null, primary key
#  description  :string           not null
#  discarded_at :datetime
#  product_code :string           not null
#  product_url  :string           not null
#  quantity     :decimal(, )      not null
#  unit_cost    :decimal(, )      not null
#  vat_included :boolean          not null
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  purchase_id  :bigint           not null
#
# Indexes
#
#  index_items_on_description_trgm   (description) USING gin
#  index_items_on_product_code_trgm  (product_code) USING gin
#  index_items_on_purchase_id        (purchase_id)
#
# Foreign Keys
#
#  fk_rails_...  (purchase_id => purchases.id)
#
class Item < ApplicationRecord
  FIXED_VAT = 1.2

  include ItemLogChanges
  include LogChanges


  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed
  after_update_commit :log_updated

  belongs_to :purchase
  has_many :item_categories
  has_many :item_logs

  validates :description, presence: true
  validates :product_code, presence: true
  validates :product_url, presence: true
  validates :quantity, presence: true, numericality: { greater_than: 0 }
  validates :unit_cost, presence: true, numericality: { greater_than_or_equal_to: 0 }
  validates :vat_included, inclusion: { in: [true, false] }

  scope :active,    -> { where(discarded_at: nil) }
  scope :discarded, -> { where.not(discarded_at: nil) }

  # for filtering to work properly
  has_many :active_item_categories, -> { where(discarded_at: nil) }, class_name: 'ItemCategory'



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

  # Total cost of this line item.
  # Multiplies by 1.2 when VAT is not already included in unit_cost.
  # VAT is fixed at 20% per REQ-31.
  #
  # @return [Numeric] line total in pounds
  def total_cost
    return unit_cost * quantity * FIXED_VAT unless vat_included

    unit_cost * quantity
  end

  # Returns the hostname portion of the product URL for compact display
  # in tables and cards (e.g. "amazon.co.uk" instead of the full link).
  #
  # @return [String] the hostname of product_url
  def link_without_protocol_and_path
    url = URI(product_url)
    url.hostname
  end
  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[description product_code unit_cost created_at updated_at]
  end

  # Allow searching through associated tables
  def self.ransackable_associations(_auth_object = nil)
    %w[active_item_categories item_categories purchase]
  end

  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Item was created",
      actor_name: self.purchase.requestor.username || "System",
      actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
      actor_id: self.purchase.requestor.id,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
      effects: {item: self.id, purchase: self.purchase_id},
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Item was removed",
      actor_name: self.purchase.requestor.username || "System",
      actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
      actor_id: self.purchase.requestor.id,
      action: "DELETE",
      importance: "LOW",
      associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
      effects: {item: self.id, purchase: self.purchase_id},
      data: {},
      )
  end

  def log_updated
    if saved_change_to_product_code?
      old_code, new_code = saved_change_to_product_code
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {product_code: {from: old_code, to: new_code}},
        )
    end

    if saved_change_to_description?
      old_description, new_description = saved_change_to_description
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: old_description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {description: {from: old_description, to: new_description}},
        )
    end

    if saved_change_to_product_url?
      old_url, new_url = saved_change_to_product_url
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {product_url: {from: old_url, to: new_url}},
        )
    end

    if saved_change_to_quantity?
      old_quantity, new_quantity = saved_change_to_quantity
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {quantity: {from: old_quantity, to: new_quantity}},
        )
    end

    if saved_change_to_unit_cost?
      old_cost, new_cost = saved_change_to_unit_cost
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: self.description},
                     purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {unit_cost: {from: ActionController::Base.helpers.number_to_currency(old_cost, unit: "£"),
                           to: ActionController::Base.helpers.number_to_currency(new_cost, unit: "£")}},
        )
    end

    if saved_change_to_vat_included?
      old_vat_included, new_vat_included = saved_change_to_vat_included
      AuditLog.create!(
        occurred_at: Time.zone.now,
        description: "Item was modified",
        actor_name: self.purchase.requestor.username || "System",
        actor_type: self.purchase&.requestor&.active_academic_accesses&.first&.team_role&.role_type || "SYSTEM",
        actor_id: self.purchase.requestor.id,
        action: "UPDATE",
        importance: "LOW",
        associated: {primary: {item: self.description}, purchase: self.purchase.brief_description, cca: self.purchase.cca.title},
        effects: {item: self.id, purchase: self.purchase_id},
        data: {vat_included: {from: old_vat_included.to_s.capitalize, to: new_vat_included.to_s.capitalize}},
        )
    end

  end
end
