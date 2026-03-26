// Assign Agentforce Service Agent User PSL + permission sets to CloudIntegrationUser
User cloudUser = [SELECT Id FROM User WHERE UserType = 'CloudIntegrationUser' LIMIT 1];
System.debug('Cloud user: ' + cloudUser.Id);

// Assign PSL
PermissionSetLicense psl = [SELECT Id FROM PermissionSetLicense WHERE DeveloperName = 'AgentforceServiceAgentUserPsl' LIMIT 1];
List<PermissionSetLicenseAssign> existingPsl = [SELECT Id FROM PermissionSetLicenseAssign WHERE AssigneeId = :cloudUser.Id AND PermissionSetLicenseId = :psl.Id];
if (existingPsl.isEmpty()) {
    insert new PermissionSetLicenseAssign(AssigneeId = cloudUser.Id, PermissionSetLicenseId = psl.Id);
    System.debug('Agentforce Service Agent User PSL assigned');
} else {
    System.debug('PSL already assigned');
}

// Assign permission sets
List<String> permsetNames = new List<String>{
    'AgentforceServiceAgentUser',
    'AgentforceServiceAgentBase',
    'AgentforceServiceAgentSecureBase'
};
List<PermissionSet> permsets = [SELECT Id, Name FROM PermissionSet WHERE Name IN :permsetNames];
Set<String> alreadyAssigned = new Set<String>();
for (PermissionSetAssignment psa : [
    SELECT PermissionSet.Name FROM PermissionSetAssignment
    WHERE AssigneeId = :cloudUser.Id AND PermissionSet.Name IN :permsetNames
]) {
    alreadyAssigned.add(psa.PermissionSet.Name);
}
List<PermissionSetAssignment> toInsert = new List<PermissionSetAssignment>();
for (PermissionSet ps : permsets) {
    if (!alreadyAssigned.contains(ps.Name)) {
        toInsert.add(new PermissionSetAssignment(AssigneeId = cloudUser.Id, PermissionSetId = ps.Id));
        System.debug('Assigning permset: ' + ps.Name);
    } else {
        System.debug('Already has: ' + ps.Name);
    }
}
if (!toInsert.isEmpty()) insert toInsert;
System.debug('Done.');
