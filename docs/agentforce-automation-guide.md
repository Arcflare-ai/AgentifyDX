# Agentforce Agent Automation Guide

A reference for fully automating Agentforce (Einstein Service Agent) creation, deployment, and testing using the Salesforce CLI — no UI steps required.

---

## Part 1: SF CLI Agent Command Sequence

The following steps take an agent from spec to live using only `sf` commands.

### Prerequisites

- A spec file (YAML) describing the agent's purpose, topics, and actions
- A DevHub org that has the `AgentforceServiceAgentUserPsl` PermissionSetLicense
- A scratch org created from a definition that includes the `EinsteinGPT` feature (see Part 2)

---

### Step 1: Generate the Authoring Bundle

```bash
sf agent generate authoring-bundle \
  --spec specs/leadCaptureSpec.yaml \
  --name LeadCaptureAgent \
  --api-name LeadCaptureAgent \
  --force-overwrite \
  --target-org <alias>
```

This generates:
- `force-app/main/default/aiAuthoringBundles/LeadCaptureAgent/LeadCaptureAgent.agent` — the Agent Script
- `force-app/main/default/bots/LeadCaptureAgent/` — Bot metadata
- `force-app/main/default/genAiPlannerBundles/` — Planner bundle

**Critical:** The generated `.agent` file contains `default_agent_user: "NEW AGENT USER"` as a placeholder. This must be patched immediately after generation:

```bash
sed -i '' \
  's/default_agent_user: "NEW AGENT USER"/default_agent_user: "friendly.agent@agentifydx-scratch.org"/' \
  force-app/main/default/aiAuthoringBundles/LeadCaptureAgent/LeadCaptureAgent.agent
```

The `default_agent_user` must be the username of a real user in the target org who has the Agentforce Service Agent permission sets assigned. If this user does not exist or lacks the correct permissions, publish will fail with an "Internal Error."

---

### Step 2: Create the Bot User

The bot user must exist in the org before publish. Create it via Apex anonymous:

```bash
sf apex run --file scripts/apex/createBotUser.apex --target-org <alias>
```

The bot user should use the **Einstein Agent User** profile. See `scripts/apex/createBotUser.apex`.

---

### Step 3: Assign the Agentforce PSL and Permission Sets

The bot user needs the `AgentforceServiceAgentUserPsl` PermissionSetLicense assigned before the three Agentforce permission sets can be assigned:

```bash
sf apex run --file scripts/apex/assignBotUserPSLAndPSG.apex --target-org <alias>
```

Permission sets assigned:
- `AgentforceServiceAgentUser`
- `AgentforceServiceAgentBase`
- `AgentforceServiceAgentSecureBase`

**Key learning:** These permission sets require the PSL to be assigned first. The PSL itself only exists in orgs provisioned with the correct feature/license (see Part 2). If the PSL is absent, this step fails silently and the bot user lacks the permissions needed for publish.

**Do not attempt to assign `sfdc_chatbot`** — it includes `ViewSetup` which is incompatible with the Einstein Agent User license. This permission set is auto-managed by the platform's `CloudIntegrationUser` system user.

---

### Step 4: Publish the Authoring Bundle

```bash
sf agent publish authoring-bundle --api-name LeadCaptureAgent --target-org <alias>
```

This is the critical step. Internally it:
1. Calls the Einstein AI Agent authoring API (`/einstein/ai-agent/v1.1/authoring/agents`)
2. Creates or updates the `BotDefinition` record
3. **Sets `BotUserId`** on the `BotDefinition` to the resolved bot user — but only if the `default_agent_user` username resolves to a user with the correct PSL and permission sets

You can verify success by querying the `BotDefinition`:

```bash
sf data query \
  --query "SELECT Id, DeveloperName, BotUserId FROM BotDefinition WHERE DeveloperName = 'LeadCaptureAgent'" \
  --target-org <alias>
```

`BotUserId` being populated is the proof that the bot user was correctly wired up. If it is null, `sf agent activate` will fail with "This Agent Type should have a user assigned."

**Note on `botUser` in Bot metadata XML:** The `botUser` field in `LeadCaptureAgent.bot-meta.xml` is populated after a successful publish but is stripped by the platform on metadata deploy. It cannot be set via `sf project deploy start` or REST/Tooling API. The only way to set `BotUserId` is through `sf agent publish authoring-bundle` with a valid bot user.

---

### Step 5: Activate the Agent

```bash
sf agent activate --api-name LeadCaptureAgent --target-org <alias>
```

Internally calls `/connect/bot-versions/{id}/activation`. Requires `BotUserId` to be set (Step 4). On success: `Agent LeadCaptureAgent activated.`

---

### Step 6: Test Interactively

```bash
sf agent preview --api-name LeadCaptureAgent --target-org <alias>
```

**Note:** This command requires an interactive terminal. It will fail with "Raw mode is not supported on the current process.stdin" if run in a non-interactive context (CI pipelines, subshells, etc.). Run directly in a terminal session.

---

### All-in-One: setup-agent.sh

The `scripts/setup-agent.sh` script runs Steps 1–5 end-to-end:

```bash
bash scripts/setup-agent.sh --target-org <alias>
```

---

## Part 2: Scratch Org Setup for Agentforce

### The Core Problem

Scratch orgs do not provision the `AgentforceServiceAgentUserPsl` PermissionSetLicense by default. Without this PSL:
- The bot user cannot receive the Agentforce permission sets
- `sf agent publish authoring-bundle` fails with "Internal Error, try again later" when a real bot username is specified
- The agent cannot be activated

### The Solution: EinsteinGPT Feature

Add `EinsteinGPT` to the `features` array in your scratch org definition. This provisions the PSL automatically at org creation.

### Working Scratch Org Definition

**`config/project-scratch-def.json`**

```json
{
  "orgName": "AgentifyDX Scratch",
  "edition": "developer",
  "features": [
    "EnableSetPasswordInApi",
    "Einstein1AIPlatform",
    "EinsteinGPT"
  ],
  "settings": {
    "lightningExperienceSettings": {
      "enableS1DesktopEnabled": true
    },
    "mobileSettings": {
      "enableS1EncryptedStoragePref2": false
    },
    "agentPlatformSettings": {
      "enableAgentPlatform": true
    },
    "einsteinGptSettings": {
      "enableEinsteinGptPlatform": true
    }
  }
}
```

**Known warning:** Org creation emits `features.2: Invalid input` for `EinsteinGPT`. This is a non-blocking Salesforce platform warning — the feature is applied and the PSL is provisioned despite the message.

### DevHub Requirements

The DevHub used to create scratch orgs must itself have `AgentforceServiceAgentUserPsl`. Confirmed working DevHubs for this project:

| Alias | Has AgentforceServiceAgentUserPsl |
|-------|----------------------------------|
| AFDEVHUB | Yes |
| AFSA | Yes (not a DevHub — cannot create scratch orgs) |
| AFSERVICEASSIST | Yes (not a DevHub — cannot create scratch orgs) |
| AGENTIFYDX | Yes |
| BOLTDEVHUB | No |
| BOLTUSA | No |
| JUSTME | No |

Use **AFDEVHUB** or **AGENTIFYDX** as the `--target-dev-hub`.

### Verified End-to-End Scratch Org Flow

```bash
# 1. Create scratch org
sf org create scratch \
  --definition-file config/project-scratch-def.json \
  --alias my-agent-scratch \
  --target-dev-hub AFDEVHUB \
  --duration-days 7

# 2. Verify PSL is present (optional sanity check)
sf data query \
  --query "SELECT DeveloperName FROM PermissionSetLicense WHERE DeveloperName = 'AgentforceServiceAgentUserPsl'" \
  --target-org my-agent-scratch

# 3. Run full agent setup
bash scripts/setup-agent.sh --target-org my-agent-scratch

# 4. Test interactively (run in your terminal directly)
sf agent preview --api-name LeadCaptureAgent --target-org my-agent-scratch
```

### What Does NOT Work (Investigated and Ruled Out)

| Approach | Why it fails |
|----------|-------------|
| `AgentforceServiceAgent` as scratch org feature | Invalid feature name — org creation fails |
| `Einstein1AIPlatform` feature alone | Provisions AI Platform but not `AgentforceServiceAgentUserPsl` |
| Assigning `botUser` via metadata deploy | Platform strips the field on deploy — ignored |
| Setting `BotUserId` via REST PATCH on BotDefinition | `entity type cannot be updated: Bot` |
| Setting `BotUserId` via Tooling API | 404 — not supported |
| Assigning `sfdc_chatbot` to bot user | Fails — `ViewSetup` permission incompatible with Einstein Agent User license |
| Using BOLTDEVHUB, BOLTUSA, or JUSTME as DevHub | These DevHubs lack `AgentforceServiceAgentUserPsl` and cannot provision it in scratch orgs |
