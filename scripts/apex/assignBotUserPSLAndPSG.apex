// Assigns Agentforce Service Agent User PSL + PSG to the bot user.
// Works in orgs that have the AgentforceServiceAgentUserPsl license available.
User botUser = [SELECT Id FROM User WHERE Username = 'friendly.agent@agentifydx-scratch.org' LIMIT 1];
System.debug('Bot user ID: ' + botUser.Id);

// 1. Assign the Agentforce Service Agent User PermissionSetLicense
PermissionSetLicense psl = [SELECT Id FROM PermissionSetLicense WHERE DeveloperName = 'AgentforceServiceAgentUserPsl' LIMIT 1];
List<PermissionSetLicenseAssign> existingPsl = [SELECT Id FROM PermissionSetLicenseAssign WHERE AssigneeId = :botUser.Id AND PermissionSetLicenseId = :psl.Id];
if (existingPsl.isEmpty()) {
    try {
        insert new PermissionSetLicenseAssign(AssigneeId = botUser.Id, PermissionSetLicenseId = psl.Id);
        System.debug('PSL assigned: AgentforceServiceAgentUserPsl');
    } catch (Exception e) {
        System.debug('PSL assign failed: ' + e.getMessage());
    }
} else {
    System.debug('PSL already assigned');
}

// 2. Assign permission sets that are now unlocked by the PSL
List<String> permsetNames = new List<String>{
    'AgentforceServiceAgentUser',
    'AgentforceServiceAgentBase',
    'AgentforceServiceAgentSecureBase'
};
List<PermissionSet> permsets = [SELECT Id, Name FROM PermissionSet WHERE Name IN :permsetNames];
Set<String> alreadyAssigned = new Set<String>();
for (PermissionSetAssignment psa : [
    SELECT PermissionSet.Name FROM PermissionSetAssignment
    WHERE AssigneeId = :botUser.Id AND PermissionSet.Name IN :permsetNames
]) {
    alreadyAssigned.add(psa.PermissionSet.Name);
}
List<PermissionSetAssignment> toInsert = new List<PermissionSetAssignment>();
for (PermissionSet ps : permsets) {
    if (!alreadyAssigned.contains(ps.Name)) {
        toInsert.add(new PermissionSetAssignment(AssigneeId = botUser.Id, PermissionSetId = ps.Id));
        System.debug('Queued: ' + ps.Name);
    } else {
        System.debug('Already assigned: ' + ps.Name);
    }
}
if (!toInsert.isEmpty()) {
    try {
        insert toInsert;
        System.debug('Assigned ' + toInsert.size() + ' permission sets.');
    } catch (Exception e) {
        System.debug('Permset assign failed: ' + e.getMessage());
    }
}
System.debug('Done.');
