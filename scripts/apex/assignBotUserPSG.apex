// Assigns the Agentforce Service Agent User PermissionSetGroup (no license req)
// to the bot user. Also assigns sfdc_aiplanner_service_permset (no license req).
User botUser = [SELECT Id FROM User WHERE Username = 'friendly.agent@agentifydx-scratch.org' LIMIT 1];
System.debug('Bot user: ' + botUser.Id);

// PermissionSetGroup assignment
PermissionSet psg = [SELECT Id, Name FROM PermissionSet WHERE Name = 'AgentforceServiceAgentUserPsg' AND Type = 'Group' LIMIT 1];
List<PermissionSetAssignment> existingPsg = [
    SELECT Id FROM PermissionSetAssignment
    WHERE AssigneeId = :botUser.Id AND PermissionSetId = :psg.Id
];
if (existingPsg.isEmpty()) {
    insert new PermissionSetAssignment(AssigneeId = botUser.Id, PermissionSetId = psg.Id);
    System.debug('Assigned PSG: ' + psg.Name);
} else {
    System.debug('PSG already assigned');
}

// sfdc_aiplanner_service_permset has no license requirement
PermissionSet aiPlanner = [SELECT Id FROM PermissionSet WHERE Name = 'sfdc_aiplanner_service_permset' LIMIT 1];
List<PermissionSetAssignment> existingAip = [
    SELECT Id FROM PermissionSetAssignment
    WHERE AssigneeId = :botUser.Id AND PermissionSetId = :aiPlanner.Id
];
if (existingAip.isEmpty()) {
    insert new PermissionSetAssignment(AssigneeId = botUser.Id, PermissionSetId = aiPlanner.Id);
    System.debug('Assigned: sfdc_aiplanner_service_permset');
} else {
    System.debug('sfdc_aiplanner_service_permset already assigned');
}

System.debug('Done.');
