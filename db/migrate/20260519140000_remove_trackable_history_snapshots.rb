# frozen_string_literal: true

# TrackableHistory has been removed. Its before_update hook used to
# insert a snapshot copy of each row whenever a StaffAccess or
# AcademicAccess was edited, stamping `archived_at` so the snapshot
# stayed out of the `.active` scope. Nothing in the app reads those
# snapshot rows, but they show up as ghost rows in the audit log page,
# so this migration removes them.
class RemoveTrackableHistorySnapshots < ActiveRecord::Migration[8.0]
  def up
    execute <<~SQL.squish
      DELETE FROM staff_accesses
      WHERE archived_at IS NOT NULL
    SQL

    execute <<~SQL.squish
      DELETE FROM academic_accesses
      WHERE archived_at IS NOT NULL
    SQL
  end

  def down
    # Snapshot rows cannot be reconstructed.
  end
end