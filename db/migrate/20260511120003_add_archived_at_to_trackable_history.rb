# frozen_string_literal: true

class AddArchivedAtToTrackableHistory < ActiveRecord::Migration[8.0]
  def change
    add_column :staff_accesses, :archived_at, :datetime
    add_column :academic_accesses, :archived_at, :datetime
    add_index :staff_accesses, :archived_at
    add_index :academic_accesses, :archived_at
  end
end
