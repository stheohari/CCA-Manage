# frozen_string_literal: true

# Adds an audit trail to models that use a `revoked_at` soft0revocation column
# (currently AcademicAccess and StaffAccess).
#
# Before any updates, inserts a snapshot copy of the row with the old values
# and `revoked_at = Time.current`, then lets the original row upodate with the
# new values. That wahy the history of what had what role when is preserved.
#
# @note The snapshot insert bypasses callbacks and validations
#   (uses ActiveRecord.insert), so model validations on the acrhived row are
#   not re-run.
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
