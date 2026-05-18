# frozen_string_literal: true

# View-layer decorator for Budget
#
# Most readers should call `budget.decorate.current_value` rather
# than reaching for `budget.budget_data.first&.value` or `.last&.value`
# directly. Draper's `delegate_all` forwards `current_value` to
# Budget#current_value which is the single source of truth for a
# budget's current allocation. Going through the decorator keeps the
# dashboard, the purchase form, the CCA show page, and the PDF
# consistent.
class BudgetDecorator < Draper::Decorator
  delegate_all

  # view-side reader: `budget.decorate.current_value` forwards to
  # Budget#current_value via Draper's delegate_all, which is the source of
  # truth for a budget's current allocation. View code that
  # previously reached for `budget.budget_data.first&.value` or
  # `budget.budget_data.last&.value` should switch to the decorator method
  # so the dashboard, the purchase form, the CCA show page, and the PDF
  # cannot drift apart.
end
