#!/bin/bash

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

AGENTS_DIR="$HOME/.kiro/agents"
AGENT_FILE="$AGENTS_DIR/aws-expert.json"

# Check if this is an update
if [ -f "$AGENT_FILE" ]; then
    echo -e "${BLUE}Updating Kiro AWS Expert Agent...${NC}\n"
    BACKUP_FILE="$AGENT_FILE.backup"
    cp "$AGENT_FILE" "$BACKUP_FILE"
    echo -e "${GREEN}✓ Backed up existing configuration${NC}"
    IS_UPDATE=true
else
    echo -e "${BLUE}Installing Kiro AWS Expert Agent...${NC}\n"
    IS_UPDATE=false
fi

# Check if Kiro CLI is installed
if ! command -v kiro-cli &> /dev/null; then
    echo -e "${RED}Error: Kiro CLI is not installed.${NC}"
    echo "Please install Kiro CLI first: https://kiro.dev/downloads"
    exit 1
fi

# Check Kiro CLI version (requires 1.24+)
KIRO_VERSION=$(kiro-cli --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+' | head -1)
if [ -n "$KIRO_VERSION" ]; then
    MAJOR=$(echo "$KIRO_VERSION" | cut -d. -f1)
    MINOR=$(echo "$KIRO_VERSION" | cut -d. -f2)
    if [ "$MAJOR" -lt 1 ] || ([ "$MAJOR" -eq 1 ] && [ "$MINOR" -lt 24 ]); then
        echo -e "${YELLOW}Warning: Kiro CLI version $KIRO_VERSION detected. Version 1.24+ is recommended.${NC}"
    fi
fi

# Create agents directory if it doesn't exist
mkdir -p "$AGENTS_DIR"

# Copy agent configuration — support both local and remote (curl | bash) install
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}" 2>/dev/null)" 2>/dev/null && pwd)"
if [ -n "$SCRIPT_DIR" ] && [ -f "$SCRIPT_DIR/agent.json" ]; then
    cp "$SCRIPT_DIR/agent.json" "$AGENT_FILE"
else
    REMOTE_URL="https://raw.githubusercontent.com/chenghit/kiro-aws-expert-agent/main/agent.json"
    if ! curl -fsSL "$REMOTE_URL" -o "$AGENT_FILE"; then
        echo -e "${RED}Error: Failed to download agent.json from GitHub.${NC}"
        exit 1
    fi
fi

if [ "$IS_UPDATE" = true ]; then
    echo -e "${GREEN}✓ Agent updated successfully!${NC}\n"
    echo -e "${YELLOW}Note:${NC} Restart your Kiro CLI session to use the updated agent."
else
    echo -e "${GREEN}✓ Agent installed successfully!${NC}\n"
    
    echo -e "${BLUE}Usage:${NC}"
    echo "  In your Kiro CLI session, reference the agent by name:"
    echo -e "  ${GREEN}> Use the aws-expert agent to find the latest Lambda features${NC}"
    echo -e "  ${GREEN}> 使用 aws-expert agent 查询如何配置 CloudFront${NC}\n"
    
    echo -e "${BLUE}Features:${NC}"
    echo "  • Access to comprehensive AWS knowledge base"
    echo "  • Official docs, blogs, What's New, and examples"
    echo "  • No authorization prompts (read-only operations)"
    echo "  • Isolated context (doesn't bloat main session)"
    echo ""
    
    echo -e "${YELLOW}Note:${NC} This agent requires internet access to query the AWS Knowledge MCP Server."
fi
