
# Models good-to-know for dev

## Creating

- Not much to mention...

### Other than creating a budget

- Budget MUST be created using `Budget.create_budget()`

## Retrieving

- Nearly every table uses a soft delete so when you want to get the current "in-use" rows
  - You have to use the scoping 'active' e.g. `ModelName::active.where( sigma => true )`
  - To get the discarded, "soft deleted" rows, go for `ModelName::discarded.where...`
  - The default scopeless behaviour gets both active and discarded which is very rarely desirable

### Budget Retrieval

- Simple as `BudgetObjectInstance.budget_data.budget`

## Updating

- Items, Suppliers and Purchases automatically stores all changes into logs through middleware/mixins 
  - So there is no need to do it manually
- Therefore, all changes are as simple as setting = on a model object and all extras are handled for you xoxo - EXCEPT FOR ->
- If you are updating `[Items, Purchases, Suppliers]`
  - Please set `ObjectInstance.log_creator_id` to the id of the person making this change so that our logs store correct data
  - Or pass that value in when explicitly calling `.update`

### Budget Updating
- When updating a budget call the `BudgetObjectInstance.update_budget` method which allows us to automatically track historical budgets - similar to logs
- This method provides an optional creator id and an optional comment if it is a manual admin override modifying the budget

## Destroying or deleting objects

- It is **!CRITICAL!** that you delete any objects with **_.destroy_**
  - **DO NOT** use **.delete** - this overrides our middleware safety
- The reasoning for all this is that every object in the database is "soft deleted"
  - They are never deleted, instead we set a discard property that allows us to ignore them in the future but retain the data for audit trails
  - Additionally, some use custom middlewares post deletion to append to logs
- Finally, these discard/revoked timestamps are **NOT** yours to touch. They manage the object lifetimes 
  - We might set these as readonly eventually

### Please never try to delete or destroy the following:
(You should have no need to)
(It simply will break everything lol)
- Purchase
- Notification
- BudgetData
- PurchaseLogs
- ItemLogs
- SupplierLogs
- ApprovalSteps