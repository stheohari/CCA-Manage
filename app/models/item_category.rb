# frozen_string_literal: true
# Join table linking items to their categories.
# Composite primary key (item_id, category).
# Categories are defined in the Category enum (electrical, mechanical, chemical, etc.).
# Uses soft-delete (discarded_at). Changes tracked via ItemCategoryLogChanges.
# == Schema Information
#
# Table name: item_categories
#
#  category     :string           not null, primary key
#  discarded_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  item_id      :bigint           not null, primary key
#
# Indexes
#
#  index_item_categories_on_category  (category)
#  index_item_categories_on_item_id   (item_id)
#
# Foreign Keys
#
#  fk_rails_...  (item_id => items.id)
#
class ItemCategory < ApplicationRecord
  include ItemCategoryLogChanges

  # Audit callbacks
  after_create_commit :log_created
  before_destroy :log_destroyed

  belongs_to :item

  validates :category, presence: true, inclusion: { in: Category.all }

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

  # Searchable attributes of the items table
  def self.ransackable_attributes(_auth_object = nil)
    %w[category]
  end


  def log_created
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Category was added",
      actor_name: self.item.purchase.requestor.username || "System",
      actor_type: self.item.purchase.requestor.active_academic_accesses&.first&.team_role.role_type || "SYSTEM",
      actor_id: self.item.purchase.requestor.id,
      action: "CREATE",
      importance: "LOW",
      associated: {primary: {category: Category.humanise(self.category), item: self.item.description}, purchase: self.item.purchase.brief_description, cca: self.item.purchase.cca.title},
      effects: {item: self.item.id, purchase: self.item.purchase_id},
      data: {},
      )
  end

  def log_destroyed
    AuditLog.create!(
      occurred_at: Time.zone.now,
      description: "Category was removed",
      actor_name: self.item.purchase.requestor.username || "System",
      actor_type: self.item.purchase.requestor.active_academic_accesses&.first&.team_role.role_type || "SYSTEM",
      actor_id: self.item.purchase.requestor.id,
      action: "DELETE",
      importance: "LOW",
      associated: {primary: {category: Category.humanise(self.category), item: self.item.description}, purchase: self.item.purchase.brief_description, cca: self.item.purchase.cca.title},
      effects: {item: self.item.id, purchase: self.item.purchase_id},
      data: {},
      )
  end


end
