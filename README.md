# AgentifyDX

Salesforce DX project for building and testing **Agentforce agents** using scratch orgs spun off the AgentifyDX Developer Edition dev hub.

---

## Prerequisites

| Requirement | Notes |
|---|---|
| [Salesforce CLI v2](https://developer.salesforce.com/docs/atlas.en-us.sfdx_setup.meta/sfdx_setup/sfdx_setup_install_cli.htm) | Run `sf --version` to confirm |
| AgentifyDX dev hub authorized | `sf org list` should show alias `AgentifyDX` under Dev Hubs |

---

## 1. Authorize the Dev Hub (first time only)

```bash
sf org login web --alias AgentifyDX --set-default-dev-hub
```

Sign in as `svet.d09daa4648a1@agentforce.com` when the browser opens.

---

## 2. Create an Agentforce Scratch Org

```bash
sf org create scratch \
  --definition-file config/project-scratch-def.json \
  --alias agentifydx-scratch \
  --target-dev-hub AgentifyDX \
  --duration-days 30
```

The scratch org definition at `config/project-scratch-def.json` includes:

- **`Einstein1AIPlatform`** feature — unlocks Agentforce, Prompt Builder, Model Builder, and the Models API
- **`agentPlatformSettings.enableAgentPlatform`** — enables the agent platform
- **`einsteinGptSettings.enableEinsteinGptPlatform`** — enables Einstein GPT

> Scratch orgs expire after the number of days specified (max 30). Create a new one when needed.

---

## 3. Open the Scratch Org

```bash
sf org open --target-org agentifydx-scratch
```

To go directly to Agentforce Setup:

```bash
sf org open \
  --path /lightning/setup/EinsteinSetupAssistant/home \
  --target-org agentifydx-scratch
```

---

## 4. Push Metadata to the Scratch Org

```bash
sf project deploy start \
  --source-dir force-app \
  --target-org agentifydx-scratch
```

---

## 5. Build Agentforce Agents

### Open Agent Builder

```bash
sf org open agent --api-name <YourAgentApiName> --target-org agentifydx-scratch
```

### Retrieve an Agent from the Org

```bash
sf project retrieve start \
  --metadata Agent:<YourAgentApiName> \
  --target-org agentifydx-scratch
```

### Deploy an Agent to the Org

Deploy supporting metadata first, then publish:

```bash
# 1. Apex (if any)
sf project deploy start --metadata ApexClass --target-org agentifydx-scratch

# 2. Flows (if any)
sf project deploy start --metadata Flow --target-org agentifydx-scratch

# 3. Agent metadata
sf project deploy start --metadata Agent:<YourAgentApiName> --target-org agentifydx-scratch

# 4. Publish
sf agent publish authoring-bundle --api-name <YourAgentApiName> --target-org agentifydx-scratch

# 5. Activate
sf agent activate --api-name <YourAgentApiName> --target-org agentifydx-scratch
```

### Preview an Agent

```bash
# Simulated mode (no real action execution — safe for testing)
sf agent preview --api-name <YourAgentApiName> --target-org agentifydx-scratch

# Live mode (executes real Apex/Flows)
sf agent preview --api-name <YourAgentApiName> --use-live-actions --target-org agentifydx-scratch
```

---

## 6. Pull Changes Back from the Scratch Org

```bash
sf project retrieve start \
  --source-dir force-app \
  --target-org agentifydx-scratch
```

Then commit and push to keep the repo in sync:

```bash
git add .
git commit -m "your message"
git push
```

---

## Useful Commands

| Task | Command |
|---|---|
| List all orgs | `sf org list` |
| See scratch org details | `sf org display --target-org agentifydx-scratch` |
| Delete a scratch org | `sf org delete scratch --target-org agentifydx-scratch` |
| List agents in org | `sf org list metadata --metadata-type Bot --target-org agentifydx-scratch` |
| Deactivate agent for edits | `sf agent deactivate --api-name <Name> --target-org agentifydx-scratch` |
| Validate before deploy | `sf project deploy start --dry-run --source-dir force-app --target-org agentifydx-scratch` |

---

## Reference

- [Agentforce Developer Guide](https://developer.salesforce.com/docs/ai/agentforce/guide)
- [Scratch Org Access — Agentforce](https://developer.salesforce.com/docs/ai/agentforce/guide/scratch-org.html)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/cli_reference.htm)
- [Agentforce DX Setup](https://developer.salesforce.com/docs/ai/agentforce/guide/agent-dx-set-up-env.html)
