# frozen_string_literal: true

# Base Draper decorator for the app.
# Every other decorator inherits from this so they share the
# PaginatingDecorator for collection rendering and `delegate_all`
# so view code can call any model method through the decorator
# without manual forwarding.
class ApplicationDecorator < Draper::Decorator
  delegate_all

  # Tells Draper to wrap decorated collections in PaginatingDecorator
  # so calling `.decorate` on a relation keeps Pagy's pagination
  # metadata available in the view.
  #
  # @return [Class] PaginatingDecorator
  def self.collection_decorator_class
    PaginatingDecorator
  end
end
