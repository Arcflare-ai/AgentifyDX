#!/bin/bash
# Full setup script for LeadCaptureAgent on a fresh scratch org.
# Usage: ./scripts/setup-agent.sh [--target-org <alias>]
#
# Steps:
#   1. Generate authoring bundle from spec
#   2. Create bot user (Einstein Agent User profile)
#   3. Publish authoring bundle (sets BotUserId via real username)
#   4. Activate agent
#
# Requires AgentforceServiceAgent feature in scratch org definition.

set -e

TARGET_ORG_FLAG=""
if [ "$1" = "--target-org" ] && [ -n "$2" ]; then
  TARGET_ORG_FLAG="--target-org $2"
fi

BOT_USER="friendly.agent@agentifydx-scratch.org"
SPEC="specs/leadCaptureSpec.yaml"
AGENT_NAME="LeadCaptureAgent"
AGENT_FILE="force-app/main/default/aiAuthoringBundles/LeadCaptureAgent/LeadCaptureAgent.agent"

echo "==> Step 1: Generate authoring bundle from spec"
mkdir -p force-app/main/default
sf agent generate authoring-bundle \
  --spec "$SPEC" \
  --name "$AGENT_NAME" \
  --api-name "$AGENT_NAME" \
  --force-overwrite \
  $TARGET_ORG_FLAG

echo "==> Patching default_agent_user"
sed -i '' "s/default_agent_user: \"NEW AGENT USER\"/default_agent_user: \"$BOT_USER\"/" "$AGENT_FILE"

echo "==> Step 2: Create bot user"
sf apex run --file scripts/apex/createBotUser.apex $TARGET_ORG_FLAG

echo "==> Step 3: Assign Agentforce PSL and permission sets to bot user"
sf apex run --file scripts/apex/assignBotUserPSLAndPSG.apex $TARGET_ORG_FLAG

echo "==> Step 4: Publish authoring bundle"
sf agent publish authoring-bundle --api-name "$AGENT_NAME" $TARGET_ORG_FLAG

echo "==> Step 5: Activate agent"
sf agent activate --api-name "$AGENT_NAME" $TARGET_ORG_FLAG

echo ""
echo "Agent is live. To test interactively, run:"
echo "  sf agent preview --api-name $AGENT_NAME $TARGET_ORG_FLAG"
