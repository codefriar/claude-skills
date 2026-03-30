# Apex Code Review: AccountProcessor

## Summary

The `AccountProcessor` class contains multiple critical issues spanning governor limits, security, error handling, and documentation. Every method in the class has at least one violation of Apex best practices.

---

## Critical Issues (Governor Limits & Performance)

### 1. SOQL Query Inside a Loop — `processAccounts`

**Rule:** `AvoidSoqlInLoops` / `OperationWithLimitsInLoop`

The `processAccounts` method executes a SOQL query on every iteration of the loop. With large lists of IDs this will hit the 100 SOQL queries per transaction governor limit and throw a `System.LimitException`.

```apex
// Current (bad)
for (Id accountId : accountIds) {
    Account acc = [SELECT Id, Name FROM Account WHERE Id = :accountId]; // SOQL in loop!
```

**Fix:** Query all accounts at once before the loop using an `IN` clause.

```apex
// Fixed
Map<Id, Account> accountMap = new Map<Id, Account>(
    [SELECT Id, Name FROM Account WHERE Id IN :accountIds]
);
for (Id accountId : accountIds) {
    Account acc = accountMap.get(accountId);
    if (acc != null) {
        acc.Name = acc.Name + ' - Processed';
    }
}
update accountMap.values();
```

---

### 2. DML Statement Inside a Loop — `processAccounts`

**Rule:** `AvoidDmlStatementsInLoops` / `OperationWithLimitsInLoop`

In addition to the SOQL-in-loop problem, `update acc` is called on each iteration. This exhausts the 150 DML statements per transaction limit for large inputs and is extremely inefficient.

```apex
// Current (bad)
for (Id accountId : accountIds) {
    ...
    update acc; // DML in loop!
}
```

**Fix:** Collect all modified records and perform a single bulk DML operation after the loop (shown in the fix above).

---

### 3. DML Statement Inside a Loop — `deleteOldTasks`

**Rule:** `AvoidDmlStatementsInLoops` / `OperationWithLimitsInLoop`

`deleteOldTasks` queries a list of Tasks correctly (outside the loop), but then calls `delete t` individually on each record inside a `for` loop. This negates the benefit of the bulk query.

```apex
// Current (bad)
for (Task t : tasks) {
    delete t; // DML in loop!
}
```

**Fix:** Delete the entire list in a single DML call.

```apex
// Fixed
delete tasks;
```

---

## Security Issues

### 4. Hardcoded Salesforce Record ID — `getSpecialAccount`

**Rule:** `AvoidHardcodingId`

The method returns an account looked up by a hardcoded 15-character record ID. This ID is environment-specific and will be invalid in any org other than the one it was originally created in (e.g., sandbox vs. production, scratch orgs).

```apex
// Current (bad)
return [SELECT Id, Name FROM Account WHERE Id = '0010000000WAr000'];
```

**Fix:** Look up the record by a stable, environment-agnostic field (e.g., a unique external ID, record type developer name, or a custom field).

```apex
// Fixed (example)
return [SELECT Id, Name FROM Account WHERE External_Id__c = 'SPECIAL_ACCOUNT' LIMIT 1];
```

---

### 5. No Sharing Declaration — Class Level

**Rule:** `ApexSharingViolations`

The class is declared as `public class AccountProcessor` with no `with sharing` or `without sharing` keyword. Omitting the sharing declaration causes the class to inherit sharing from its caller, which is unpredictable and can lead to unintended data access or inadvertent security bypasses.

```apex
// Current (bad)
public class AccountProcessor { ... }

// Fixed
public with sharing class AccountProcessor { ... }
```

---

### 6. No CRUD / FLS Enforcement — `processAccounts` and `deleteOldTasks`

**Rule:** `ApexCRUDViolation`

All methods that query and modify records do so without checking whether the running user has the necessary Create, Read, Update, or Delete permissions, or Field Level Security (FLS) on the fields being read. This can allow users to perform data operations they should not be permitted to do.

**Fix:** Use `WITH SECURITY_ENFORCED` in SOQL queries and/or check `Schema.sObjectType` permissions before DML.

```apex
// Example fix for processAccounts query
[SELECT Id, Name FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
```

---

## Error Handling Issues

### 7. Empty Catch Block — `processWithError`

**Rule:** `EmptyCatchBlock`

The `catch` block in `processWithError` is completely empty. Swallowed exceptions hide failures from callers and make debugging impossible. There is no way to know whether the method succeeded or silently failed.

```apex
// Current (bad)
} catch (Exception e) {
    // Completely empty — exception is silently swallowed
}
```

**Fix:** At minimum, log the exception. Ideally, rethrow or handle it meaningfully.

```apex
// Fixed
} catch (Exception e) {
    System.debug(LoggingLevel.ERROR, 'AccountProcessor.processWithError failed: ' + e.getMessage());
    throw e; // Or handle gracefully
}
```

---

## Documentation Issues

### 8. No ApexDoc Comments — All Methods and the Class

**Rule:** `ApexDoc`

The class and none of its public methods have ApexDoc comments. All public and global classes, methods, and properties should have ApexDoc documentation describing their purpose, parameters, and return values.

```apex
// Fixed example
/**
 * Processes a list of accounts by appending ' - Processed' to each name.
 * @param accountIds The list of Account IDs to process.
 */
public void processAccounts(List<Id> accountIds) { ... }
```

---

## Style Issues

### 9. Short / Non-Descriptive Variable Name — `deleteOldTasks`

**Rule:** `LocalVariableNamingConventions`

The loop variable `t` is a single character, violating the convention that local variables must be camelCase and at least 3 characters long.

```apex
// Current (bad)
for (Task t : tasks) { ... }

// Fixed
for (Task task : tasks) { ... }
```

---

## Issue Summary Table

| # | Method | Rule Violated | Severity |
|---|--------|---------------|----------|
| 1 | `processAccounts` | `AvoidSoqlInLoops` | Critical |
| 2 | `processAccounts` | `AvoidDmlStatementsInLoops` | Critical |
| 3 | `deleteOldTasks` | `AvoidDmlStatementsInLoops` | Critical |
| 4 | `getSpecialAccount` | `AvoidHardcodingId` | High |
| 5 | Class declaration | `ApexSharingViolations` | High |
| 6 | `processAccounts`, `deleteOldTasks` | `ApexCRUDViolation` | High |
| 7 | `processWithError` | `EmptyCatchBlock` | High |
| 8 | All methods + class | `ApexDoc` | Medium |
| 9 | `deleteOldTasks` | `LocalVariableNamingConventions` | Low |

---

## Recommended Refactored Class

```apex
/**
 * Handles bulk processing operations for Account and Task records.
 */
public with sharing class AccountProcessor {

    /**
     * Appends ' - Processed' to the Name of each Account in the provided list.
     * Performs a single bulk query and a single bulk update to stay within governor limits.
     * @param accountIds The list of Account IDs to process.
     */
    public void processAccounts(List<Id> accountIds) {
        Map<Id, Account> accountMap = new Map<Id, Account>(
            [SELECT Id, Name FROM Account WHERE Id IN :accountIds WITH SECURITY_ENFORCED]
        );
        for (Id accountId : accountIds) {
            Account acc = accountMap.get(accountId);
            if (acc != null) {
                acc.Name = acc.Name + ' - Processed';
            }
        }
        if (!accountMap.isEmpty()) {
            update accountMap.values();
        }
    }

    /**
     * Deletes all Tasks whose ActivityDate is more than 30 days in the past.
     */
    public void deleteOldTasks() {
        List<Task> tasks = [
            SELECT Id FROM Task
            WHERE ActivityDate < :Date.today().addDays(-30)
            WITH SECURITY_ENFORCED
        ];
        if (!tasks.isEmpty()) {
            delete tasks;
        }
    }

    /**
     * Retrieves the designated "special" account by its stable external identifier.
     * @return The special Account record, or null if not found.
     */
    public Account getSpecialAccount() {
        List<Account> results = [
            SELECT Id, Name FROM Account
            WHERE External_Id__c = 'SPECIAL_ACCOUNT'
            WITH SECURITY_ENFORCED
            LIMIT 1
        ];
        return results.isEmpty() ? null : results[0];
    }

    /**
     * Demonstrates safe error handling with logged exception information.
     */
    public void processWithError() {
        try {
            List<Account> accounts = [SELECT Id FROM Account LIMIT 1];
            if (!accounts.isEmpty()) {
                update accounts[0];
            }
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'AccountProcessor.processWithError failed: ' + e.getMessage());
            throw e;
        }
    }
}
```
