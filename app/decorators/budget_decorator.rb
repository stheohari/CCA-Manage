# frozen_string_literal: true

class BudgetDecorator < Draper::Decorator
  delegate_all

  # view-side reader: `budget.decorate.current_value` forwards to
  # Budget#current_value via Draper's delegate_all, which is the source of
  # truth for a budget's current allocation. View code that
  # previously reached for `budget.budget_data.first&.value` or
  # `budget.budget_data.last&.value` should switch to the decorator method
  # so the dashboard, the purchase form, the CCA show page, and the PDF
  # cannot drift apart again.
end
