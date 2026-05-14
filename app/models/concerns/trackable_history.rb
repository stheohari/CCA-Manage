# frozen_string_literal: true

module TrackableHistory
  extend ActiveSupport::Concern

  included do
    before_update :archive_previous_state, if: :requires_archiving?
  end

  private

  def requires_archiving?
    changed? && changed.exclude?('revoked_at') && changed.exclude?('created_at') && changed.exclude?('archived_at')
  end

  def archive_previous_state
    old_attrs = attributes.dup

    changes.each do |attr_name, (old_val, _new_val)|
      old_attrs[attr_name] = old_val
    end

    old_attrs.delete('id')
    old_attrs['revoked_at']  = Time.current
    old_attrs['archived_at'] = Time.current

    self.class.insert(old_attrs)
  end
end
