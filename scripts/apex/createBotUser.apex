// Creates the bot user required by LeadCaptureAgent.bot-meta.xml
// botUser: friendly.agent@agentifydx-scratch.org
// Profile: Einstein Agent User

Profile p = [SELECT Id FROM Profile WHERE Name = 'Einstein Agent User' LIMIT 1];

List<User> existing = [SELECT Id, Username FROM User WHERE Username = 'friendly.agent@agentifydx-scratch.org' LIMIT 1];

if (existing.isEmpty()) {
    User botUser = new User(
        Username      = 'friendly.agent@agentifydx-scratch.org',
        Email         = 'friendly.agent@agentifydx-scratch.org',
        FirstName     = 'Lead Capture',
        LastName      = 'Agent',
        Alias         = 'lcagent',
        TimeZoneSidKey    = 'America/Los_Angeles',
        LocaleSidKey      = 'en_US',
        EmailEncodingKey  = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId         = p.Id
    );
    insert botUser;
    System.debug('Bot user created: ' + botUser.Id);
} else {
    System.debug('Bot user already exists: ' + existing[0].Id);
}
