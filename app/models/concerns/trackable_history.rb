# frozen_string_literal: true

module TrackableHistory
  extend ActiveSupport::Concern

  # This module is used on models where a history is tracked by setting an old record to revoked
  # The strategy to maintain integrity between classes
  # is to duplicate the record with the old values - setting revoked at
  # and update the current record with the new values
  included do
    before_update :archive_previous_state, if: :requires_archiving?
  end

  private

  def requires_archiving?
    changed? && !changed.include?('revoked_at') && !changed.include?('created_at')
  end

  def archive_previous_state
    old_attrs = attributes.dup

    changes.each do |attr_name, (old_val, _new_val)|
      old_attrs[attr_name] = old_val
    end

    old_attrs.delete('id')

    old_attrs['revoked_at'] = Time.current

    self.class.insert(old_attrs)
  end
end
