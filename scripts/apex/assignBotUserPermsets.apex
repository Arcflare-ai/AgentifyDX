// Assigns required permission sets to the Agentforce bot user
User botUser = [SELECT Id FROM User WHERE Username = 'friendly.agent@agentifydx-scratch.org' LIMIT 1];

List<String> permsetNames = new List<String>{
    'AgentforceServiceAgentUser',
    'AgentforceServiceAgentBase',
    'AgentforceServiceAgentSecureBase',
    'sfdc_chatbot',
    'sfdc_aiplanner_service_permset'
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
        System.debug('Assigning: ' + ps.Name);
    } else {
        System.debug('Already assigned: ' + ps.Name);
    }
}

if (!toInsert.isEmpty()) {
    insert toInsert;
    System.debug('Assigned ' + toInsert.size() + ' permission sets.');
} else {
    System.debug('No new permission sets to assign.');
}
