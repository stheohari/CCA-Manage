# frozen_string_literal: true

module ItemLogChanges
  extend ActiveSupport::Concern

  included do
    attr_accessor :log_creator_id
    after_destroy :log_destroy
  end

  private


  def log_destroy
    ItemLog.create!(
      item_id: id,
      creator_id: self.log_creator_id,
      field_changed: 'item_removed',
      old_value: "",
      new_value: ""
    )
  end
end
