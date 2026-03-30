# Approach Transcript

## Task
Write a production-ready Apex trigger on Opportunity that, when a deal moves to Closed Won:
1. Updates the related Account's `Last_Deal_Date__c` field.
2. Creates a follow-up Task assigned to the Account Owner.

## Approach

### Architecture: Thin Trigger + Handler Class
The trigger itself (`OpportunityTrigger`) is kept to a single method call. All business logic lives in `OpportunityTriggerHandler`. This is the standard Salesforce separation-of-concerns pattern and makes the logic unit-testable without DML-triggering the trigger itself.

### Bulkification
- No SOQL or DML inside any loop.
- A single `[SELECT Id, OwnerId FROM Account WHERE Id IN :accountIds]` query fetches all needed Account data upfront.
- Account updates and Task inserts are each collected into lists and issued as single `Database.update` / `Database.insert` calls.
- When multiple Closed Won Opportunities belong to the same Account in one batch, the handler picks the latest `CloseDate` for `Last_Deal_Date__c` rather than overwriting with an arbitrary value.

### Re-entrancy Guard
A `static Boolean hasRun` flag prevents recursive trigger execution if the Account/Task DML causes the trigger to fire again (e.g., via workflow rules or other automations that update Opportunities).

### Partial Failure Handling
`Database.update(list, false)` and `Database.insert(list, false)` are used with `allOrNone = false` so a single bad record does not roll back the entire batch. Failures are logged via `System.debug` at `ERROR` level; in a real org this would be extended to Platform Events or a custom error object.

### Test Coverage
The test class covers:
- **Bulk scenario** — 200 records processed in one call (governor limit stress test).
- **Negative case** — stage change to something other than Closed Won fires no logic.
- **Idempotency** — re-updating an already-Closed-Won record does not create duplicate tasks.
- **Re-entrancy guard reset** — static flag is false at the start of each test transaction.

### Custom Field Assumption
`Last_Deal_Date__c` is assumed to be a `Date` field on the `Account` object. It must be created in the org before deploying this trigger.
