# Approach: ContactNeedsReviewBatch (without skill)

## Task
Write a batch Apex class that finds all Contacts not updated in over 90 days and sets `Needs_Review__c` to `true`. Include a test class.

## Approach

### Batch class design
- Implemented `Database.Batchable<SObject>` and `Schedulable` on a single class so it can be both run on demand and scheduled.
- The `start()` method uses `Database.getQueryLocator` with a SOQL query that filters on `LastModifiedDate < :cutoff` (cutoff = 90 days ago) AND `Needs_Review__c = false`. Excluding already-flagged records prevents unnecessary DML and keeps the query selective.
- The `execute()` method iterates the scope, sets the flag, then calls `Database.update(toUpdate, false)` (partial success) so a single bad record does not roll back the entire chunk. Errors are logged via `System.debug`.
- The `finish()` method queries `AsyncApexJob` to log a summary (status, batches processed, error count).

### Key decisions
- **Partial-success DML** (`allOrNone = false`): safer for production batches; individual record failures are logged rather than failing the entire batch.
- **Filter on `Needs_Review__c = false`**: makes the query more selective and avoids pointless updates on already-flagged records.
- **Strict `<` threshold**: a contact whose `LastModifiedDate` is exactly 90 days ago is *not* flagged; only contacts strictly older than 90 days qualify.
- **Batch size 200**: default recommendation that stays well within SOQL/DML governor limits per chunk.

### Test class design
Five test methods cover the main scenarios:

| Test method | What it verifies |
|---|---|
| `testStaleContactsFlagged` | A contact 91 days old gets `Needs_Review__c = true` |
| `testRecentContactsNotFlagged` | A contact 30 days old is left untouched |
| `testBoundaryContact_ExactlyNinetyDaysNotFlagged` | Boundary condition: exactly 90 days old is NOT flagged |
| `testAlreadyFlaggedContactNotReprocessed` | Idempotency: already-true contacts are excluded from the query |
| `testBulkProcessing` | 210 stale contacts are all flagged (exercises multi-chunk behavior) |
| `testSchedulable` | `Schedulable.execute()` wires up without error |

`Test.setCreatedDate()` is used to backdate `CreatedDate` / `LastModifiedDate` within the test context, which is the standard Salesforce-supported mechanism for time-based testing.

## Files produced
- `solution.apex` — `ContactNeedsReviewBatch` class + `ContactNeedsReviewBatchTest` test class
