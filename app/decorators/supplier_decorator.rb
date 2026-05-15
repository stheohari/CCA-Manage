# frozen_string_literal: true

# Decorator stub for Supplier.
# Currently has no custom display methods (Draper's `delegate_all`
# forwards every call to the model). Add presentation methods here
# if supplier views start needing formatted strings, badges, or
# wrapped tags.
class SupplierDecorator < Draper::Decorator
  delegate_all

  # Define presentation-specific methods here. Helpers are accessed through
  # `helpers` (aka `h`). You can override attributes, for example:
  #
  #   def created_at
  #     helpers.content_tag :span, class: 'time' do
  #       object.created_at.strftime("%a %m/%d/%y")
  #     end
  #   end
end
