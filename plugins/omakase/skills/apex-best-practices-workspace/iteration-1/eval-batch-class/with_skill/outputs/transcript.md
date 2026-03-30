# Best Practices Applied - ContactNeedsReviewBatch

## Summary

This solution implements a batch Apex class to find Contacts not updated in over 90 days and flag them for review. The following best practices from the apex-best-practices skill were applied throughout.

## Best Practices Applied

### Security

- **ApexSharingViolations**: Declared `public with sharing class ContactNeedsReviewBatch` to explicitly enforce sharing rules.
- **ApexCRUDViolation**: Used `WITH SECURITY_ENFORCED` in the SOQL query. Also checked `Schema.sObjectType.Contact.fields.Needs_Review__c.isUpdateable()` before performing DML in the `execute` method.
- **ApexSOQLInjection**: Used a bind variable (`:cutoffDate`) in the SOQL query instead of string concatenation.

### Governor Limits / Performance

- **AvoidDmlStatementsInLoops**: DML (`update`) is performed once outside the loop on the collected `contactsToUpdate` list.
- **AvoidSoqlInLoops**: No SOQL queries inside loops. All querying is done in the `start` method via `QueryLocator`.
- **AvoidNonRestrictiveQueries**: The SOQL query uses a `WHERE` clause filtering by `LastModifiedDate` and `Needs_Review__c` — no unrestricted full-table scans.
- **OperationWithLimitsInLoop**: No DML, SOQL, SOSL, or async operations inside loops.

### Code Style

- **ClassNamingConventions**: Both classes use PascalCase (`ContactNeedsReviewBatch`, `ContactNeedsReviewBatchTest`).
- **FieldNamingConventions**: Instance/local variables use camelCase; constant uses UPPER_CASE (`DAYS_WITHOUT_UPDATE`, `BATCH_SIZE`, etc.).
- **MethodNamingConventions**: Methods use camelCase (`start`, `execute`, `finish`, `makeData`, etc.).
- **LocalVariableNamingConventions**: Local variables are camelCase and descriptive (`cutoffDate`, `contactsToUpdate`, `staleContact`).
- **FormalParameterNamingConventions**: Method parameters use camelCase (`bc`, `contacts`).
- **FieldDeclarationsShouldBeAtStart**: The constant `DAYS_WITHOUT_UPDATE` is declared at the top of the class before any methods.
- **OneDeclarationPerLine**: Each variable is declared on its own line.
- **ForLoopsMustUseBraces**: All for-loops use braces.
- **IfStmtsMustUseBraces**: All if statements use braces.

### Documentation

- **ApexDoc**: ApexDoc comments provided for the class and all public methods, including `@param` and `@return` tags where applicable.

### Testing

- **ApexUnitTestClassShouldHaveAsserts**: Every test method contains at least one `Assert` call.
- **ApexAssertionsShouldIncludeMessage**: Every assertion includes a descriptive failure message.
- **TestMethodsMustBeInTestClasses**: All test methods are in the `@IsTest` annotated class `ContactNeedsReviewBatchTest`.
- **AAA pattern**: Tests follow Arrange-Act-Assert structure with `Test.startTest()` / `Test.stopTest()` wrapping batch execution.
- Tests cover: stale contacts flagged, recent contacts skipped, already-flagged contacts skipped, and empty dataset edge case.

### Design

- **AvoidDeeplyNestedIfStmts**: Nesting is kept shallow (max 2 levels).
- **CyclomaticComplexity**: Each method has a low cyclomatic complexity (well under 10).
- **AvoidStatefulDatabaseResult**: The batch class does not implement `Database.Stateful` and does not store `Database.SaveResult` objects as instance variables.

### Error Prone

- **EmptyCatchBlock**: No empty catch blocks exist in this code.
- **ApexCSRF**: No DML in constructors, initializers, or `init` methods.
- **AvoidHardcodingId**: No hardcoded Salesforce record IDs.
- **EmptyStatementBlock**: The `finish` method body contains a comment explaining intent rather than being silently empty.
