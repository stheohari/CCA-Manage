# frozen_string_literal: true

# Base class for every ActiveRecord model in the app.
# Marked as the primary abstract class so Rails knows not to look for
# a table called application_records. New models should inherit from this.
class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class
end
