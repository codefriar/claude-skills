/**
 * Trigger on Opportunity that fires on insert and update events.
 * Delegates all logic to OpportunityTriggerHandler to keep the trigger thin.
 */
trigger OpportunityTrigger on Opportunity (after insert, after update) {
    OpportunityTriggerHandler handler = new OpportunityTriggerHandler();

    if (Trigger.isAfter) {
        if (Trigger.isInsert) {
            handler.onAfterInsert(Trigger.new);
        } else if (Trigger.isUpdate) {
            handler.onAfterUpdate(Trigger.new, Trigger.oldMap);
        }
    }
}


// ─────────────────────────────────────────────────────────────────────────────
// Handler class
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Handles Opportunity trigger logic.
 * When a deal moves to Closed Won, updates the related Account's
 * Last_Deal_Date__c field and creates a follow-up Task for the account owner.
 */
public with sharing class OpportunityTriggerHandler {

    // ── Constants ────────────────────────────────────────────────────────────

    private static final String STAGE_CLOSED_WON = 'Closed Won';
    private static final String TASK_SUBJECT = 'Follow-up after Closed Won deal';
    private static final String TASK_STATUS = 'Not Started';
    private static final String TASK_PRIORITY = 'Normal';
    private static final Integer TASK_DUE_DAYS_OFFSET = 7;

    // ── Public entry points ──────────────────────────────────────────────────

    /**
     * Handles logic for after-insert trigger context.
     * @param newOpportunities The list of newly inserted Opportunities.
     */
    public void onAfterInsert(List<Opportunity> newOpportunities) {
        processClosedWonOpportunities(newOpportunities, null);
    }

    /**
     * Handles logic for after-update trigger context.
     * @param newOpportunities The list of updated Opportunities (new values).
     * @param oldOpportunityMap The map of Opportunities before the update.
     */
    public void onAfterUpdate(
        List<Opportunity> newOpportunities,
        Map<Id, Opportunity> oldOpportunityMap
    ) {
        processClosedWonOpportunities(newOpportunities, oldOpportunityMap);
    }

    // ── Private helpers ──────────────────────────────────────────────────────

    /**
     * Core processing method. Identifies opportunities that transitioned to
     * Closed Won and orchestrates the account update and task creation.
     * @param newOpportunities List of Opportunity records in the new state.
     * @param oldOpportunityMap Map of Opportunity records in the old state (null on insert).
     */
    private void processClosedWonOpportunities(
        List<Opportunity> newOpportunities,
        Map<Id, Opportunity> oldOpportunityMap
    ) {
        Set<Id> accountIds = collectClosedWonAccountIds(newOpportunities, oldOpportunityMap);

        if (accountIds.isEmpty()) {
            return;
        }

        Map<Id, Account> accountMap = queryAccounts(accountIds);
        updateAccountLastDealDates(newOpportunities, oldOpportunityMap, accountMap);
        createFollowUpTasks(newOpportunities, oldOpportunityMap, accountMap);
    }

    /**
     * Collects Account IDs from Opportunities that transitioned to Closed Won.
     * @param newOpportunities The new-state Opportunity list.
     * @param oldOpportunityMap The old-state Opportunity map (may be null).
     * @return A set of Account Ids associated with newly-closed-won Opportunities.
     */
    private Set<Id> collectClosedWonAccountIds(
        List<Opportunity> newOpportunities,
        Map<Id, Opportunity> oldOpportunityMap
    ) {
        Set<Id> accountIds = new Set<Id>();

        for (Opportunity opp : newOpportunities) {
            if (isTransitioningToClosedWon(opp, oldOpportunityMap) && opp.AccountId != null) {
                accountIds.add(opp.AccountId);
            }
        }

        return accountIds;
    }

    /**
     * Determines whether an Opportunity is transitioning into the Closed Won stage.
     * @param opp The Opportunity in its new state.
     * @param oldOpportunityMap The map of pre-update values (null for inserts).
     * @return True if the Opportunity is newly Closed Won.
     */
    private Boolean isTransitioningToClosedWon(
        Opportunity opp,
        Map<Id, Opportunity> oldOpportunityMap
    ) {
        if (opp.StageName != STAGE_CLOSED_WON) {
            return false;
        }

        if (oldOpportunityMap == null) {
            return true;
        }

        Opportunity oldOpp = oldOpportunityMap.get(opp.Id);
        return oldOpp == null || oldOpp.StageName != STAGE_CLOSED_WON;
    }

    /**
     * Queries Account records for a given set of IDs, enforcing CRUD/FLS.
     * @param accountIds The set of Account Ids to query.
     * @return A map of Account Id to Account record.
     */
    private Map<Id, Account> queryAccounts(Set<Id> accountIds) {
        Map<Id, Account> accountMap = new Map<Id, Account>();

        List<Account> accounts = [
            SELECT Id, OwnerId, Last_Deal_Date__c
            FROM Account
            WHERE Id IN :accountIds
            WITH SECURITY_ENFORCED
        ];

        for (Account acc : accounts) {
            accountMap.put(acc.Id, acc);
        }

        return accountMap;
    }

    /**
     * Updates each Account's Last_Deal_Date__c to today's date for all
     * Opportunities that transitioned to Closed Won.
     * @param newOpportunities The new-state Opportunity list.
     * @param oldOpportunityMap The old-state Opportunity map (may be null).
     * @param accountMap The map of Account Id to Account record.
     */
    private void updateAccountLastDealDates(
        List<Opportunity> newOpportunities,
        Map<Id, Opportunity> oldOpportunityMap,
        Map<Id, Account> accountMap
    ) {
        if (!Schema.sObjectType.Account.fields.Last_Deal_Date__c.isUpdateable()) {
            return;
        }

        List<Account> accountsToUpdate = new List<Account>();
        Set<Id> processedAccountIds = new Set<Id>();
        Date today = Date.today();

        for (Opportunity opp : newOpportunities) {
            if (!isTransitioningToClosedWon(opp, oldOpportunityMap)) {
                continue;
            }

            if (opp.AccountId == null || processedAccountIds.contains(opp.AccountId)) {
                continue;
            }

            Account acc = accountMap.get(opp.AccountId);
            if (acc != null) {
                acc.Last_Deal_Date__c = today;
                accountsToUpdate.add(acc);
                processedAccountIds.add(opp.AccountId);
            }
        }

        if (!accountsToUpdate.isEmpty()) {
            update accountsToUpdate;
        }
    }

    /**
     * Creates follow-up Tasks assigned to the Account owner for each
     * Opportunity that transitioned to Closed Won.
     * @param newOpportunities The new-state Opportunity list.
     * @param oldOpportunityMap The old-state Opportunity map (may be null).
     * @param accountMap The map of Account Id to Account record.
     */
    private void createFollowUpTasks(
        List<Opportunity> newOpportunities,
        Map<Id, Opportunity> oldOpportunityMap,
        Map<Id, Account> accountMap
    ) {
        if (!Schema.sObjectType.Task.isCreateable()) {
            return;
        }

        List<Task> tasksToInsert = new List<Task>();
        Date dueDate = Date.today().addDays(TASK_DUE_DAYS_OFFSET);

        for (Opportunity opp : newOpportunities) {
            if (!isTransitioningToClosedWon(opp, oldOpportunityMap)) {
                continue;
            }

            if (opp.AccountId == null) {
                continue;
            }

            Account acc = accountMap.get(opp.AccountId);
            if (acc == null) {
                continue;
            }

            Task followUpTask = buildFollowUpTask(opp, acc, dueDate);
            tasksToInsert.add(followUpTask);
        }

        if (!tasksToInsert.isEmpty()) {
            insert tasksToInsert;
        }
    }

    /**
     * Builds a follow-up Task record for the given Opportunity and Account.
     * @param opp The Closed Won Opportunity.
     * @param acc The related Account (used for OwnerId).
     * @param dueDate The due date for the Task.
     * @return A new Task record ready for insertion.
     */
    private Task buildFollowUpTask(Opportunity opp, Account acc, Date dueDate) {
        Task followUpTask = new Task();
        followUpTask.Subject = TASK_SUBJECT;
        followUpTask.WhatId = opp.AccountId;
        followUpTask.WhoId = null;
        followUpTask.OwnerId = acc.OwnerId;
        followUpTask.ActivityDate = dueDate;
        followUpTask.Status = TASK_STATUS;
        followUpTask.Priority = TASK_PRIORITY;
        followUpTask.Description = 'Auto-created: Opportunity "' + opp.Name + '" moved to Closed Won.';
        return followUpTask;
    }
}


// ─────────────────────────────────────────────────────────────────────────────
// Test class
// ─────────────────────────────────────────────────────────────────────────────

/**
 * Unit tests for OpportunityTriggerHandler.
 * Verifies that Closed Won transitions correctly update Account.Last_Deal_Date__c
 * and create follow-up Tasks, including bulk and negative-path scenarios.
 */
@IsTest
private class OpportunityTriggerHandlerTest {

    // ── Test setup ───────────────────────────────────────────────────────────

    @TestSetup
    static void setupTestData() {
        Account testAccount = new Account(Name = 'Test Account');
        insert testAccount;

        Opportunity openOpp = new Opportunity(
            Name = 'Open Opp',
            AccountId = testAccount.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert openOpp;
    }

    // ── Helper methods ───────────────────────────────────────────────────────

    private static Account getTestAccount() {
        return [SELECT Id, OwnerId, Last_Deal_Date__c FROM Account LIMIT 1];
    }

    private static Opportunity getOpenOpp() {
        return [SELECT Id, Name, AccountId, StageName FROM Opportunity WHERE StageName != 'Closed Won' LIMIT 1];
    }

    // ── Test methods ─────────────────────────────────────────────────────────

    @IsTest
    static void testUpdateToClosedWonUpdatesAccount() {
        Opportunity opp = getOpenOpp();

        Test.startTest();
        opp.StageName = 'Closed Won';
        update opp;
        Test.stopTest();

        Account updatedAccount = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :opp.AccountId];
        Assert.areEqual(
            Date.today(),
            updatedAccount.Last_Deal_Date__c,
            'Account Last_Deal_Date__c should be set to today when Opportunity moves to Closed Won'
        );
    }

    @IsTest
    static void testUpdateToClosedWonCreatesTask() {
        Opportunity opp = getOpenOpp();

        Test.startTest();
        opp.StageName = 'Closed Won';
        update opp;
        Test.stopTest();

        List<Task> createdTasks = [
            SELECT Subject, OwnerId, ActivityDate, WhatId
            FROM Task
            WHERE WhatId = :opp.AccountId
        ];

        Assert.areEqual(1, createdTasks.size(), 'Exactly one follow-up Task should be created');
        Assert.areEqual(
            'Follow-up after Closed Won deal',
            createdTasks[0].Subject,
            'Task subject should match expected value'
        );
        Assert.areEqual(
            Date.today().addDays(7),
            createdTasks[0].ActivityDate,
            'Task due date should be 7 days from today'
        );
    }

    @IsTest
    static void testNoTaskCreatedWhenNotClosedWon() {
        Opportunity opp = getOpenOpp();

        Test.startTest();
        opp.StageName = 'Needs Analysis';
        update opp;
        Test.stopTest();

        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :opp.AccountId];
        Assert.areEqual(0, createdTasks.size(), 'No Task should be created when Stage is not Closed Won');
    }

    @IsTest
    static void testNoAccountUpdateWhenNotClosedWon() {
        Opportunity opp = getOpenOpp();

        Test.startTest();
        opp.StageName = 'Value Proposition';
        update opp;
        Test.stopTest();

        Account acc = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :opp.AccountId];
        Assert.isNull(
            acc.Last_Deal_Date__c,
            'Account Last_Deal_Date__c should not be updated when Stage is not Closed Won'
        );
    }

    @IsTest
    static void testAlreadyClosedWonDoesNotCreateDuplicateTask() {
        Opportunity opp = getOpenOpp();
        opp.StageName = 'Closed Won';
        update opp;

        Test.startTest();
        opp.Description = 'Some other field change';
        update opp;
        Test.stopTest();

        List<Task> createdTasks = [SELECT Id FROM Task WHERE WhatId = :opp.AccountId];
        Assert.areEqual(
            1,
            createdTasks.size(),
            'Only one Task should exist when the Opportunity was already Closed Won before the second update'
        );
    }

    @IsTest
    static void testBulkUpdateToClosedWon() {
        Account bulkAccount = new Account(Name = 'Bulk Test Account');
        insert bulkAccount;

        List<Opportunity> bulkOpps = new List<Opportunity>();
        Integer oppCount = 200;

        for (Integer idx = 0; idx < oppCount; idx++) {
            bulkOpps.add(new Opportunity(
                Name = 'Bulk Opp ' + idx,
                AccountId = bulkAccount.Id,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            ));
        }
        insert bulkOpps;

        Test.startTest();
        for (Opportunity opp : bulkOpps) {
            opp.StageName = 'Closed Won';
        }
        update bulkOpps;
        Test.stopTest();

        Account updatedBulkAccount = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :bulkAccount.Id];
        Assert.areEqual(
            Date.today(),
            updatedBulkAccount.Last_Deal_Date__c,
            'Account Last_Deal_Date__c should be set to today after bulk Closed Won update'
        );

        List<Task> bulkTasks = [SELECT Id FROM Task WHERE WhatId = :bulkAccount.Id];
        Assert.areEqual(
            oppCount,
            bulkTasks.size(),
            'One Task should be created per Closed Won Opportunity in a bulk context'
        );
    }

    @IsTest
    static void testInsertAsClosedWonCreatesTaskAndUpdatesAccount() {
        Account acc = getTestAccount();

        Opportunity newClosedOpp = new Opportunity(
            Name = 'Direct Closed Won Insert',
            AccountId = acc.Id,
            StageName = 'Closed Won',
            CloseDate = Date.today()
        );

        Test.startTest();
        insert newClosedOpp;
        Test.stopTest();

        Account updatedAccount = [SELECT Last_Deal_Date__c FROM Account WHERE Id = :acc.Id];
        Assert.areEqual(
            Date.today(),
            updatedAccount.Last_Deal_Date__c,
            'Account Last_Deal_Date__c should be updated when a new Closed Won Opportunity is inserted'
        );

        List<Task> insertedTasks = [SELECT Id FROM Task WHERE WhatId = :acc.Id];
        Assert.areEqual(
            1,
            insertedTasks.size(),
            'One follow-up Task should be created when a Closed Won Opportunity is inserted'
        );
    }

    @IsTest
    static void testTaskOwnerIsAccountOwner() {
        Opportunity opp = getOpenOpp();
        Account acc = getTestAccount();

        Test.startTest();
        opp.StageName = 'Closed Won';
        update opp;
        Test.stopTest();

        List<Task> createdTasks = [SELECT OwnerId FROM Task WHERE WhatId = :opp.AccountId];
        Assert.areEqual(1, createdTasks.size(), 'One Task should be created');
        Assert.areEqual(
            acc.OwnerId,
            createdTasks[0].OwnerId,
            'Task OwnerId should match the Account OwnerId'
        );
    }
}
