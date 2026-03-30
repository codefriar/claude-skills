/**
 * Batch Apex class that finds all Contacts not updated in over 90 days
 * and sets their Needs_Review__c checkbox to true.
 *
 * Schedule with: Database.executeBatch(new ContactNeedsReviewBatch(), 200);
 */
public with sharing class ContactNeedsReviewBatch implements Database.Batchable<SObject> {

    private static final Integer DAYS_WITHOUT_UPDATE = 90;

    /**
     * Queries all Contacts that have not been updated in over 90 days
     * and have Needs_Review__c set to false.
     *
     * @param bc The batch context provided by the platform.
     * @return A QueryLocator for the batch records to process.
     */
    public Database.QueryLocator start(Database.BatchableContext bc) {
        DateTime cutoffDate = DateTime.now().addDays(-DAYS_WITHOUT_UPDATE);
        return Database.getQueryLocator(
            [
                SELECT Id, Needs_Review__c
                FROM Contact
                WHERE LastModifiedDate < :cutoffDate
                AND Needs_Review__c = false
                WITH SECURITY_ENFORCED
            ]
        );
    }

    /**
     * Processes each batch of Contacts, setting Needs_Review__c to true.
     *
     * @param bc The batch context provided by the platform.
     * @param contacts The list of Contact records to process in this chunk.
     */
    public void execute(Database.BatchableContext bc, List<Contact> contacts) {
        List<Contact> contactsToUpdate = new List<Contact>();

        for (Contact con : contacts) {
            con.Needs_Review__c = true;
            contactsToUpdate.add(con);
        }

        if (!contactsToUpdate.isEmpty()) {
            if (Schema.sObjectType.Contact.fields.Needs_Review__c.isUpdateable()) {
                update contactsToUpdate;
            }
        }
    }

    /**
     * Called after all batches have been processed. No post-processing required.
     *
     * @param bc The batch context provided by the platform.
     */
    public void finish(Database.BatchableContext bc) {
        // No post-processing required for this batch job.
    }
}


/**
 * Test class for ContactNeedsReviewBatch.
 * Verifies that stale Contacts get Needs_Review__c set to true,
 * and that recently-updated Contacts are not affected.
 */
@IsTest
private class ContactNeedsReviewBatchTest {

    private static final Integer STALE_DAYS = 91;
    private static final Integer RECENT_DAYS = 10;
    private static final Integer BATCH_SIZE = 200;

    /**
     * Creates test Contact records with a backdated LastModifiedDate
     * using Test.setCreatedDate to simulate stale records.
     */
    @TestSetup
    static void makeData() {
        List<Contact> contacts = new List<Contact>();

        Contact staleContact = new Contact(
            LastName = 'StaleContact',
            Needs_Review__c = false
        );
        contacts.add(staleContact);

        Contact recentContact = new Contact(
            LastName = 'RecentContact',
            Needs_Review__c = false
        );
        contacts.add(recentContact);

        insert contacts;

        // Backdate the stale contact's LastModifiedDate to simulate 91 days without update
        Test.setCreatedDate(contacts[0].Id, DateTime.now().addDays(-STALE_DAYS));
    }

    /**
     * Verifies that a Contact not modified in over 90 days has
     * Needs_Review__c set to true after the batch runs.
     */
    @IsTest
    static void testStaleContactFlaggedForReview() {
        Contact staleContact = [
            SELECT Id, Needs_Review__c, LastName
            FROM Contact
            WHERE LastName = 'StaleContact'
            LIMIT 1
        ];

        Test.startTest();
        ContactNeedsReviewBatch batchJob = new ContactNeedsReviewBatch();
        Database.executeBatch(batchJob, BATCH_SIZE);
        Test.stopTest();

        Contact updatedContact = [
            SELECT Id, Needs_Review__c
            FROM Contact
            WHERE Id = :staleContact.Id
            LIMIT 1
        ];

        Assert.areEqual(
            true,
            updatedContact.Needs_Review__c,
            'Stale contact should have Needs_Review__c set to true'
        );
    }

    /**
     * Verifies that a recently-updated Contact is not flagged for review.
     */
    @IsTest
    static void testRecentContactNotFlagged() {
        Contact recentContact = [
            SELECT Id, Needs_Review__c, LastName
            FROM Contact
            WHERE LastName = 'RecentContact'
            LIMIT 1
        ];

        Test.startTest();
        ContactNeedsReviewBatch batchJob = new ContactNeedsReviewBatch();
        Database.executeBatch(batchJob, BATCH_SIZE);
        Test.stopTest();

        Contact unchangedContact = [
            SELECT Id, Needs_Review__c
            FROM Contact
            WHERE Id = :recentContact.Id
            LIMIT 1
        ];

        Assert.areEqual(
            false,
            unchangedContact.Needs_Review__c,
            'Recently updated contact should not have Needs_Review__c set to true'
        );
    }

    /**
     * Verifies that Contacts already flagged with Needs_Review__c = true
     * are excluded from the query and not re-processed unnecessarily.
     */
    @IsTest
    static void testAlreadyFlaggedContactSkipped() {
        Contact alreadyFlagged = new Contact(
            LastName = 'AlreadyFlagged',
            Needs_Review__c = true
        );
        insert alreadyFlagged;
        Test.setCreatedDate(alreadyFlagged.Id, DateTime.now().addDays(-STALE_DAYS));

        Test.startTest();
        ContactNeedsReviewBatch batchJob = new ContactNeedsReviewBatch();
        Database.executeBatch(batchJob, BATCH_SIZE);
        Test.stopTest();

        Contact result = [
            SELECT Id, Needs_Review__c
            FROM Contact
            WHERE Id = :alreadyFlagged.Id
            LIMIT 1
        ];

        Assert.areEqual(
            true,
            result.Needs_Review__c,
            'Contact already flagged should remain flagged after batch runs'
        );
    }

    /**
     * Verifies batch runs successfully when there are no qualifying Contacts.
     */
    @IsTest
    static void testBatchRunsWithNoStaleContacts() {
        // Delete all contacts to ensure empty dataset
        delete [SELECT Id FROM Contact];

        Test.startTest();
        ContactNeedsReviewBatch batchJob = new ContactNeedsReviewBatch();
        Id batchJobId = Database.executeBatch(batchJob, BATCH_SIZE);
        Test.stopTest();

        Assert.isNotNull(
            batchJobId,
            'Batch job should return a valid job ID even with no records to process'
        );
    }
}
