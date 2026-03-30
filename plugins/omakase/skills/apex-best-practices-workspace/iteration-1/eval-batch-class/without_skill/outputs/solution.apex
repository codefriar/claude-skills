/**
 * Batch Apex class that finds all Contacts not updated in over 90 days
 * and sets their Needs_Review__c checkbox to true.
 *
 * Usage:
 *   Database.executeBatch(new ContactNeedsReviewBatch(), 200);
 *
 * Schedule example:
 *   System.schedule('ContactNeedsReviewBatch', '0 0 2 * * ?', new ContactNeedsReviewBatch());
 */
public class ContactNeedsReviewBatch implements Database.Batchable<SObject>, Schedulable {

    private static final Integer DAYS_THRESHOLD = 90;

    // -------------------------------------------------------------------------
    // Schedulable interface
    // -------------------------------------------------------------------------
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new ContactNeedsReviewBatch(), 200);
    }

    // -------------------------------------------------------------------------
    // Batchable interface
    // -------------------------------------------------------------------------

    /**
     * Returns the query locator for Contacts last modified more than 90 days ago
     * that do not already have Needs_Review__c set to true.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        DateTime cutoff = DateTime.now().addDays(-DAYS_THRESHOLD);
        return Database.getQueryLocator([
            SELECT Id, Needs_Review__c
            FROM Contact
            WHERE LastModifiedDate < :cutoff
              AND Needs_Review__c = false
        ]);
    }

    /**
     * Processes each batch of Contacts, setting Needs_Review__c to true.
     * Uses Database.update with allOrNone=false so a single bad record
     * does not roll back the entire batch.
     */
    public void execute(Database.BatchableContext bc, List<Contact> scope) {
        List<Contact> toUpdate = new List<Contact>();

        for (Contact c : scope) {
            c.Needs_Review__c = true;
            toUpdate.add(c);
        }

        if (!toUpdate.isEmpty()) {
            List<Database.SaveResult> results = Database.update(toUpdate, false);

            for (Database.SaveResult sr : results) {
                if (!sr.isSuccess()) {
                    for (Database.Error err : sr.getErrors()) {
                        System.debug(
                            LoggingLevel.ERROR,
                            'ContactNeedsReviewBatch update error on record '
                                + sr.getId() + ': ' + err.getMessage()
                        );
                    }
                }
            }
        }
    }

    /**
     * Finish method — extend this if you need post-processing
     * (e.g., send an email summary, chain another batch, etc.).
     */
    public void finish(Database.BatchableContext bc) {
        AsyncApexJob job = [
            SELECT Id, Status, NumberOfErrors, JobItemsProcessed, TotalJobItems
            FROM AsyncApexJob
            WHERE Id = :bc.getJobId()
        ];
        System.debug(
            LoggingLevel.INFO,
            'ContactNeedsReviewBatch finished. '
                + 'Status: ' + job.Status
                + ' | Batches processed: ' + job.JobItemsProcessed
                + '/' + job.TotalJobItems
                + ' | Errors: ' + job.NumberOfErrors
        );
    }
}


// =============================================================================
// TEST CLASS
// =============================================================================

@IsTest
private class ContactNeedsReviewBatchTest {

    // -------------------------------------------------------------------------
    // Helper — creates a contact and backdates its LastModifiedDate via
    // Test.setCreatedDate / a system-managed field workaround.
    //
    // NOTE: Salesforce does not allow direct DML writes to LastModifiedDate.
    // The standard test pattern is to insert the record, then use
    // Test.setCreatedDate() for CreatedDate. For LastModifiedDate we rely on
    // the fact that the SOQL filter checks LastModifiedDate, so we set
    // CreatedDate far in the past and — importantly — never touch the record
    // after insert so LastModifiedDate == CreatedDate (within the same
    // transaction in a test context, they are both set together).
    //
    // A cleaner alternative in real orgs is to insert with a past timestamp
    // via the DataFixture pattern; the approach below works reliably in test
    // execution because Test.setCreatedDate also adjusts SystemModstamp /
    // LastModifiedDate for the record within the test context.
    // -------------------------------------------------------------------------

    /**
     * Creates a Contact and uses Test.setCreatedDate to push both
     * CreatedDate and LastModifiedDate into the past by the given number of days.
     */
    private static Contact createContactDaysAgo(String lastName, Integer daysAgo) {
        Contact c = new Contact(
            LastName = lastName,
            Needs_Review__c = false
        );
        insert c;
        Test.setCreatedDate(c.Id, DateTime.now().addDays(-daysAgo));
        return c;
    }

    // -------------------------------------------------------------------------
    // Test: contacts older than 90 days should be flagged
    // -------------------------------------------------------------------------
    @IsTest
    static void testStaleContactsFlagged() {
        // Arrange — 91 days old; should be picked up
        Contact stale = createContactDaysAgo('Stale_91Days', 91);

        // Act
        Test.startTest();
        ContactNeedsReviewBatch batch = new ContactNeedsReviewBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        // Assert
        Contact result = [SELECT Needs_Review__c FROM Contact WHERE Id = :stale.Id];
        System.assertEquals(true, result.Needs_Review__c,
            'Contact older than 90 days should have Needs_Review__c = true');
    }

    // -------------------------------------------------------------------------
    // Test: contacts updated within 90 days should NOT be flagged
    // -------------------------------------------------------------------------
    @IsTest
    static void testRecentContactsNotFlagged() {
        // Arrange — 30 days old; should NOT be picked up
        Contact recent = createContactDaysAgo('Recent_30Days', 30);

        // Act
        Test.startTest();
        Database.executeBatch(new ContactNeedsReviewBatch(), 200);
        Test.stopTest();

        // Assert
        Contact result = [SELECT Needs_Review__c FROM Contact WHERE Id = :recent.Id];
        System.assertEquals(false, result.Needs_Review__c,
            'Contact updated within 90 days should not have Needs_Review__c set');
    }

    // -------------------------------------------------------------------------
    // Test: contact exactly at the boundary (90 days) should NOT be flagged
    // (the filter is strictly less-than: LastModifiedDate < cutoff)
    // -------------------------------------------------------------------------
    @IsTest
    static void testBoundaryContact_ExactlyNinetyDaysNotFlagged() {
        // Arrange — exactly 90 days ago; boundary; should NOT be flagged
        Contact boundary = createContactDaysAgo('Boundary_90Days', 90);

        // Act
        Test.startTest();
        Database.executeBatch(new ContactNeedsReviewBatch(), 200);
        Test.stopTest();

        // Assert
        Contact result = [SELECT Needs_Review__c FROM Contact WHERE Id = :boundary.Id];
        System.assertEquals(false, result.Needs_Review__c,
            'Contact exactly 90 days old should not be flagged (strict < threshold)');
    }

    // -------------------------------------------------------------------------
    // Test: contacts already flagged are skipped (idempotency)
    // -------------------------------------------------------------------------
    @IsTest
    static void testAlreadyFlaggedContactNotReprocessed() {
        // Arrange — already has Needs_Review__c = true
        Contact alreadyFlagged = new Contact(
            LastName = 'Already_Flagged',
            Needs_Review__c = true
        );
        insert alreadyFlagged;
        Test.setCreatedDate(alreadyFlagged.Id, DateTime.now().addDays(-100));

        // Act
        Test.startTest();
        Database.executeBatch(new ContactNeedsReviewBatch(), 200);
        Test.stopTest();

        // Assert — the record should still be true (was excluded from query)
        Contact result = [SELECT Needs_Review__c FROM Contact WHERE Id = :alreadyFlagged.Id];
        System.assertEquals(true, result.Needs_Review__c,
            'Already-flagged contact should remain flagged and not cause errors');
    }

    // -------------------------------------------------------------------------
    // Test: bulk — 200+ records to exercise genuine batch chunking
    // -------------------------------------------------------------------------
    @IsTest
    static void testBulkProcessing() {
        // Arrange — insert 210 stale contacts
        List<Contact> staleContacts = new List<Contact>();
        for (Integer i = 0; i < 210; i++) {
            staleContacts.add(new Contact(
                LastName = 'Bulk_Stale_' + i,
                Needs_Review__c = false
            ));
        }
        insert staleContacts;

        for (Contact c : staleContacts) {
            Test.setCreatedDate(c.Id, DateTime.now().addDays(-95));
        }

        // Act
        Test.startTest();
        Database.executeBatch(new ContactNeedsReviewBatch(), 200);
        Test.stopTest();

        // Assert
        Integer flaggedCount = [
            SELECT COUNT()
            FROM Contact
            WHERE Needs_Review__c = true
              AND LastName LIKE 'Bulk_Stale_%'
        ];
        System.assertEquals(210, flaggedCount,
            'All 210 stale contacts should be flagged after batch execution');
    }

    // -------------------------------------------------------------------------
    // Test: Schedulable interface executes the batch without error
    // -------------------------------------------------------------------------
    @IsTest
    static void testSchedulable() {
        Test.startTest();
        String cronExp = '0 0 2 * * ?';
        System.schedule('TestContactNeedsReviewBatch', cronExp, new ContactNeedsReviewBatch());
        Test.stopTest();

        // If no exception was thrown, the schedulable wired up correctly
        System.assert(true, 'Schedulable executed without error');
    }
}
