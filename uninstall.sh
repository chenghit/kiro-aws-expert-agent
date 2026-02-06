#!/bin/bash

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${BLUE}Uninstalling Kiro AWS Expert Agent...${NC}\n"

AGENTS_DIR="$HOME/.kiro/agents"
AGENT_FILE="$AGENTS_DIR/aws-expert.json"

# Check if agent is installed
if [ ! -f "$AGENT_FILE" ]; then
    echo -e "${YELLOW}Agent is not installed.${NC}"
    exit 0
fi

# Remove agent configuration
rm "$AGENT_FILE"
echo -e "${GREEN}✓ Agent uninstalled successfully!${NC}\n"

# Remove backup if exists
BACKUP_FILE="$AGENT_FILE.backup"
if [ -f "$BACKUP_FILE" ]; then
    rm "$BACKUP_FILE"
    echo -e "${GREEN}✓ Removed backup file${NC}"
fi

echo -e "${YELLOW}Note:${NC} Restart your Kiro CLI session if it's currently running."
