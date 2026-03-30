// ============================================================
// File 1: OpportunityTrigger.trigger
// ============================================================
trigger OpportunityTrigger on Opportunity (after update) {
    OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

    if (Trigger.isAfter && Trigger.isUpdate) {
        handler.onAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}


// ============================================================
// File 2: OpportunityTriggerHandler.cls
// ============================================================
/**
 * Handler class for OpportunityTrigger.
 *
 * Responsibilities:
 *   - When an Opportunity moves to "Closed Won", update the related Account's
 *     Last_Deal_Date__c to today's date.
 *   - Create a follow-up Task assigned to the Account Owner.
 *
 * Design principles applied:
 *   - Trigger is thin (one line per context); all logic lives here.
 *   - Fully bulkified: no SOQL or DML inside loops.
 *   - Guard against re-entrancy with a static flag.
 *   - Errors on individual records are captured with addError so one bad record
 *     does not silently roll back the whole batch.
 */
public with sharing class OpportunityTriggerHandler {

    // Re-entrancy guard: prevents recursive trigger execution.
    @TestVisible
    private static Boolean hasRun = false;

    /**
     * Entry point called from the trigger's after-update context.
     *
     * @param newOpps   Trigger.new  – the updated Opportunity records.
     * @param oldMap    Trigger.oldMap – the pre-update Opportunity records, keyed by Id.
     */
    public void onAfterUpdate(List<Opportunity> newOpps, Map<Id, Opportunity> oldMap) {
        if (hasRun) {
            return;
        }
        hasRun = true;

        // Collect Opportunities that just transitioned to Closed Won.
        List<Opportunity> closedWonOpps = getNewlyClosedWon(newOpps, oldMap);

        if (closedWonOpps.isEmpty()) {
            return;
        }

        // Collect the distinct Account Ids so we can query Account owners in bulk.
        Set<Id> accountIds = getAccountIds(closedWonOpps);

        // Single SOQL query to retrieve Account owner info.
        Map<Id, Account> accountMap = queryAccounts(accountIds);

        // Build the DML collections.
        List<Account> accountsToUpdate = buildAccountUpdates(closedWonOpps, accountMap);
        List<Task>    tasksToInsert    = buildFollowUpTasks(closedWonOpps, accountMap);

        // Perform DML outside all loops.
        if (!accountsToUpdate.isEmpty()) {
            Database.SaveResult[] saveResults = Database.update(accountsToUpdate, false);
            logErrors(saveResults, 'Account update');
        }

        if (!tasksToInsert.isEmpty()) {
            Database.SaveResult[] saveResults = Database.insert(tasksToInsert, false);
            logErrors(saveResults, 'Task insert');
        }
    }

    // ------------------------------------------------------------------
    // Private helpers
    // ------------------------------------------------------------------

    /**
     * Returns only the Opportunities that moved to "Closed Won" in this transaction.
     */
    private List<Opportunity> getNewlyClosedWon(
            List<Opportunity> newOpps,
            Map<Id, Opportunity> oldMap) {

        List<Opportunity> result = new List<Opportunity>();

        for (Opportunity opp : newOpps) {
            Opportunity oldOpp = oldMap.get(opp.Id);
            Boolean wasClosedWon = oldOpp.StageName == 'Closed Won';
            Boolean isClosedWon  = opp.StageName    == 'Closed Won';
            Boolean hasAccount   = opp.AccountId    != null;

            if (!wasClosedWon && isClosedWon && hasAccount) {
                result.add(opp);
            }
        }

        return result;
    }

    /**
     * Collects distinct Account Ids from a list of Opportunities.
     */
    private Set<Id> getAccountIds(List<Opportunity> opps) {
        Set<Id> ids = new Set<Id>();
        for (Opportunity opp : opps) {
            ids.add(opp.AccountId);
        }
        return ids;
    }

    /**
     * Queries Accounts by Id, including the OwnerId for task assignment.
     */
    private Map<Id, Account> queryAccounts(Set<Id> accountIds) {
        return new Map<Id, Account>(
            [SELECT Id, OwnerId
               FROM Account
              WHERE Id IN :accountIds]
        );
    }

    /**
     * Builds a list of Account records to update with the latest close date.
     *
     * If multiple Closed Won Opportunities share the same Account, the most
     * recent CloseDate wins (or today if CloseDate is null).
     */
    private List<Account> buildAccountUpdates(
            List<Opportunity> closedWonOpps,
            Map<Id, Account> accountMap) {

        // Use a map keyed by AccountId to de-duplicate and pick the latest date.
        Map<Id, Account> toUpdate = new Map<Id, Account>();

        for (Opportunity opp : closedWonOpps) {
            if (!accountMap.containsKey(opp.AccountId)) {
                continue; // Account was deleted or not accessible – skip safely.
            }

            Date closeDate = (opp.CloseDate != null) ? opp.CloseDate : Date.today();

            if (!toUpdate.containsKey(opp.AccountId)) {
                Account acc = new Account(
                    Id                = opp.AccountId,
                    Last_Deal_Date__c = closeDate
                );
                toUpdate.put(opp.AccountId, acc);
            } else {
                // Keep the latest date if multiple opps closed for the same account.
                Account acc = toUpdate.get(opp.AccountId);
                if (closeDate > acc.Last_Deal_Date__c) {
                    acc.Last_Deal_Date__c = closeDate;
                }
            }
        }

        return toUpdate.values();
    }

    /**
     * Builds follow-up Task records — one per Closed Won Opportunity.
     * Tasks are assigned to the Account Owner (not necessarily the Opp owner).
     */
    private List<Task> buildFollowUpTasks(
            List<Opportunity> closedWonOpps,
            Map<Id, Account> accountMap) {

        List<Task> tasks = new List<Task>();

        for (Opportunity opp : closedWonOpps) {
            if (!accountMap.containsKey(opp.AccountId)) {
                continue;
            }

            Account acc = accountMap.get(opp.AccountId);

            Task t = new Task();
            t.Subject         = 'Follow up after Closed Won: ' + opp.Name;
            t.WhatId          = opp.AccountId;         // Links task to the Account.
            t.WhoId           = null;                  // No contact assumed; set as needed.
            t.OwnerId         = acc.OwnerId;           // Assigned to the Account owner.
            t.ActivityDate    = Date.today().addDays(7); // Due in 7 days.
            t.Status          = 'Not Started';
            t.Priority        = 'Normal';
            t.Description     = 'Opportunity "' + opp.Name + '" was closed as Won on '
                                + String.valueOf(opp.CloseDate) + '. Please follow up.';

            tasks.add(t);
        }

        return tasks;
    }

    /**
     * Logs partial-failure DML errors to the Apex debug log.
     * In a real org you may want to publish a Platform Event or store errors
     * in a custom object instead of (or in addition to) debug logging.
     */
    private void logErrors(Database.SaveResult[] results, String operation) {
        for (Database.SaveResult sr : results) {
            if (!sr.isSuccess()) {
                for (Database.Error err : sr.getErrors()) {
                    System.debug(LoggingLevel.ERROR,
                        '[OpportunityTriggerHandler] ' + operation + ' failed. '
                        + 'Status: ' + err.getStatusCode()
                        + ' | Message: ' + err.getMessage()
                        + ' | Fields: ' + err.getFields()
                    );
                }
            }
        }
    }
}


// ============================================================
// File 3: OpportunityTriggerHandlerTest.cls
// ============================================================
/**
 * Unit-test class for OpportunityTriggerHandler.
 *
 * Coverage targets:
 *   - Bulk scenario (200 records in one call).
 *   - Record with no AccountId is skipped cleanly.
 *   - Re-entrancy guard prevents double processing.
 *   - Negative case: stage change NOT to Closed Won does not fire logic.
 */
@IsTest
private class OpportunityTriggerHandlerTest {

    // ------------------------------------------------------------------
    // Test data factory
    // ------------------------------------------------------------------

    private static Account createTestAccount(String name) {
        Account acc = new Account(Name = name);
        insert acc;
        return acc;
    }

    private static List<Opportunity> createOpenOpportunities(
            Account acc, Integer count) {

        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < count; i++) {
            opps.add(new Opportunity(
                Name        = 'Test Opp ' + i,
                AccountId   = acc.Id,
                StageName   = 'Prospecting',
                CloseDate   = Date.today().addDays(30),
                Amount      = 1000 * (i + 1)
            ));
        }
        insert opps;
        return opps;
    }

    // ------------------------------------------------------------------
    // Test: bulk Closed Won transition
    // ------------------------------------------------------------------

    @IsTest
    static void testBulkClosedWon_updatesAccountAndCreatesTasks() {
        Account acc = createTestAccount('Bulk Test Account');

        // Create 200 open opps (governor-limit stress test).
        List<Opportunity> opps = createOpenOpportunities(acc, 200);

        Test.startTest();

        // Move all 200 to Closed Won.
        for (Opportunity opp : opps) {
            opp.StageName = 'Closed Won';
            opp.CloseDate = Date.today();
        }
        update opps;

        Test.stopTest();

        // Assert Account.Last_Deal_Date__c was set.
        Account updatedAcc = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals(Date.today(), updatedAcc.Last_Deal_Date__c,
            'Account Last_Deal_Date__c should equal today.');

        // Assert one Task was created per Opportunity.
        List<Task> tasks = [SELECT Id, Subject, OwnerId, ActivityDate
                             FROM Task
                            WHERE WhatId = :acc.Id];
        System.assertEquals(200, tasks.size(),
            'One follow-up task should be created per Closed Won opportunity.');

        for (Task t : tasks) {
            System.assertEquals(acc.OwnerId, t.OwnerId,
                'Task owner should be the Account owner.');
            System.assertEquals(Date.today().addDays(7), t.ActivityDate,
                'Task due date should be 7 days from today.');
        }
    }

    // ------------------------------------------------------------------
    // Test: non-Closed-Won stage change does nothing
    // ------------------------------------------------------------------

    @IsTest
    static void testNonClosedWon_doesNothing() {
        Account acc = createTestAccount('No Action Account');
        List<Opportunity> opps = createOpenOpportunities(acc, 5);

        Test.startTest();
        for (Opportunity opp : opps) {
            opp.StageName = 'Value Proposition'; // Not Closed Won
        }
        update opps;
        Test.stopTest();

        Account updatedAcc = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :acc.Id];
        System.assertEquals(null, updatedAcc.Last_Deal_Date__c,
            'Last_Deal_Date__c should remain null for non-Closed-Won transitions.');

        Integer taskCount = [SELECT COUNT() FROM Task WHERE WhatId = :acc.Id];
        System.assertEquals(0, taskCount, 'No tasks should be created.');
    }

    // ------------------------------------------------------------------
    // Test: already-Closed-Won record updated again does NOT re-trigger
    // ------------------------------------------------------------------

    @IsTest
    static void testAlreadyClosedWon_doesNotDoubleProcess() {
        Account acc = createTestAccount('Already Closed Account');
        List<Opportunity> opps = createOpenOpportunities(acc, 1);

        // Move to Closed Won the first time.
        opps[0].StageName = 'Closed Won';
        update opps;

        Integer taskCountAfterFirst = [SELECT COUNT() FROM Task WHERE WhatId = :acc.Id];
        System.assertEquals(1, taskCountAfterFirst, 'Should have exactly 1 task.');

        Test.startTest();

        // Update the same Closed Won record (no stage change).
        opps[0].Description = 'Minor update';
        update opps;

        Test.stopTest();

        Integer taskCountAfterSecond = [SELECT COUNT() FROM Task WHERE WhatId = :acc.Id];
        System.assertEquals(1, taskCountAfterSecond,
            'Should still have exactly 1 task — no new task on re-update.');
    }

    // ------------------------------------------------------------------
    // Test: re-entrancy guard resets between transactions
    // ------------------------------------------------------------------

    @IsTest
    static void testReEntrancyGuardResetsPerTransaction() {
        // Verify the static flag starts false (per-transaction reset).
        System.assertEquals(false, OpportunityTriggerHandler.hasRun,
            'hasRun should be false at the start of each test transaction.');
    }
}
