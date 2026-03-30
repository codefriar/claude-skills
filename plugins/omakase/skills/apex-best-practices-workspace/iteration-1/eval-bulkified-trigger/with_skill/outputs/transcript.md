# Apex Best Practices Applied

## Solution Overview

Implemented an Opportunity trigger that detects transitions to "Closed Won" and:
1. Updates `Last_Deal_Date__c` on the related Account.
2. Creates a follow-up Task assigned to the Account owner, due in 7 days.

The solution consists of three components in `solution.apex`:
- `OpportunityTrigger` — thin trigger that delegates all logic to the handler.
- `OpportunityTriggerHandler` — handler class with all business logic.
- `OpportunityTriggerHandlerTest` — full test class with 7 test methods.

---

## Best Practices Applied

### Governor Limits (AvoidDmlStatementsInLoops, AvoidSoqlInLoops, OperationWithLimitsInLoop)

- All SOQL (Account query) is performed once outside any loop using a collected `Set<Id>`.
- All DML (`update accountsToUpdate`, `insert tasksToInsert`) is batched into lists and executed once outside loops.
- Loops never contain SOQL, DML, or other limit-consuming operations.

### Bulkification (AvoidDirectAccessTriggerMap)

- `Trigger.new` is iterated with a for-each loop — no index-based access.
- Logic correctly handles 200+ records in a single transaction (verified by `testBulkUpdateToClosedWon`).
- Deduplication with `processedAccountIds` prevents multiple Account updates for the same Account.

### Security (ApexSharingViolations, ApexCRUDViolation, ApexSOQLInjection)

- `public with sharing class OpportunityTriggerHandler` declares sharing mode explicitly.
- SOQL uses `WITH SECURITY_ENFORCED` to enforce field-level security.
- `Schema.sObjectType.Account.fields.Last_Deal_Date__c.isUpdateable()` and `Schema.sObjectType.Task.isCreateable()` guard DML operations.
- All SOQL uses bind variables (`:accountIds`) — no dynamic query string concatenation.

### Trigger Architecture (thin trigger pattern)

- The trigger body contains only dispatcher logic; all business logic lives in the handler class.
- Separate `onAfterInsert` and `onAfterUpdate` entry points keep logic clean and testable.

### Transition Detection

- `isTransitioningToClosedWon()` correctly handles both insert (null `oldOpportunityMap`) and update contexts.
- Re-updates of already-Closed Won Opportunities do not create duplicate Tasks or re-trigger Account updates.

### Naming Conventions (ClassNamingConventions, FieldNamingConventions, MethodNamingConventions)

- Classes: PascalCase (`OpportunityTriggerHandler`, `OpportunityTriggerHandlerTest`).
- Methods: camelCase (`onAfterUpdate`, `processClosedWonOpportunities`, `buildFollowUpTask`).
- Constants: UPPER_CASE (`STAGE_CLOSED_WON`, `TASK_DUE_DAYS_OFFSET`).
- Local variables and parameters: camelCase, descriptive, >= 3 characters.

### Code Style (FieldDeclarationsShouldBeAtStart, ForLoopsMustUseBraces, IfStmtsMustUseBraces, OneDeclarationPerLine)

- All constants and fields declared at the top of the class, before any methods.
- All `if` statements and `for` loops use braces.
- One variable declared per line throughout.

### Design (AvoidDeeplyNestedIfStmts, CyclomaticComplexity, ExcessiveParameterList)

- Early `return` and `continue` guards reduce nesting depth to two levels maximum.
- Methods are focused with low cyclomatic complexity; no method exceeds ~5 decision points.
- No method has more than 4 parameters.
- Logic is decomposed into small, single-purpose private methods.

### Documentation (ApexDoc)

- ApexDoc comments on the class, all public methods, and all private methods.
- `@param` and `@return` tags present where applicable.

### Error Prone (ApexCSRF, AvoidHardcodingId)

- No DML in constructors, static initializers, or `init` methods.
- No hardcoded Salesforce IDs anywhere in the code.

### Performance (AvoidDebugStatements, AvoidNonRestrictiveQueries)

- No `System.debug()` calls in production code.
- SOQL query filters by `Id IN :accountIds` — never unrestricted.

### Testing (ApexUnitTestClassShouldHaveAsserts, ApexAssertionsShouldIncludeMessage, TestMethodsMustBeInTestClasses)

- All test methods are in the `@IsTest` class.
- Every test method contains at least one `Assert.*` call.
- Every assertion includes a descriptive message string.
- Tests use `Test.startTest()` / `Test.stopTest()` to reset governor limit counters.
- Covers: normal update, insert-as-closed-won, no-op (wrong stage), idempotency (already closed won), bulk (200 records), and task-owner verification.
