# frozen_string_literal: true

# Collection decorator used by every ApplicationDecorator subclass.
# Wraps an ActiveRecord::Relation or Pagy result so that calling
# `.decorate` on a collection still gives each item ites decorator
# while preserving pagination metadata for views.
class PaginatingDecorator < Draper::CollectionDecorator
  include Draper::AutomaticDelegation
end
