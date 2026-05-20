

# All the audit logging methods need to be able to access the current logged-in user
# This cannot be done in models from the standard session so we need a
# CurrentAttributes model to do this, intended for this use case
# It can be accessed from the model and is in-memory and request-isolated
class Current < ActiveSupport::CurrentAttributes
  attribute :user
end