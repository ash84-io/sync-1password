#!/bin/bash

# Sync environment variables from .env file to 1Password Secure Note
# Usage: ./sync-env-to-1password.sh <env_file_path> <vault_name> <item_title>

set -e

# Color definitions
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Argument validation
if [ "$#" -lt 3 ]; then
    echo -e "${RED}❌ Usage: $0 <env_file_path> <vault_name> <item_title>${NC}"
    echo -e "${YELLOW}Example: $0 .env.prod 'Private' 'Data Pipeline Payment Consumer - PROD'${NC}"
    exit 1
fi

ENV_FILE="$1"
VAULT_NAME="$2"
ITEM_TITLE="$3"

# Check if environment variable file exists
if [ ! -f "$ENV_FILE" ]; then
    echo -e "${RED}❌ Environment variable file not found: $ENV_FILE${NC}"
    exit 1
fi

# Check if 1Password CLI is installed
if ! command -v op &> /dev/null; then
    echo -e "${RED}❌ 1Password CLI (op) is not installed.${NC}"
    echo -e "${YELLOW}Install: brew install 1password-cli${NC}"
    exit 1
fi

# Check 1Password sign-in status
if ! op account list &> /dev/null; then
    echo -e "${YELLOW}🔐 Sign-in to 1Password required...${NC}"
    eval $(op signin)
fi

echo -e "${GREEN}✅ 1Password CLI ready${NC}"
echo -e "${YELLOW}📄 Environment variable file: $ENV_FILE${NC}"
echo -e "${YELLOW}🗄️  Vault: $VAULT_NAME${NC}"
echo -e "${YELLOW}📝 Item title: $ITEM_TITLE${NC}"
echo ""

# Check if item already exists
ITEM_EXISTS=$(op item get "$ITEM_TITLE" --vault "$VAULT_NAME" 2>/dev/null || echo "")

if [ -n "$ITEM_EXISTS" ]; then
    echo -e "${YELLOW}⚠️  Item '$ITEM_TITLE' already exists.${NC}"
    read -p "Overwrite? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${RED}❌ Operation cancelled.${NC}"
        exit 1
    fi
    
    # Delete existing item
    echo -e "${YELLOW}🗑️  Deleting existing item...${NC}"
    op item delete "$ITEM_TITLE" --vault "$VAULT_NAME"
fi

# Read environment variables and create field array
declare -a FIELDS
NOTE_CONTENT="Environment Variables for $ITEM_TITLE\n\n"

echo -e "${GREEN}📖 Reading environment variables...${NC}"

while IFS='=' read -r key value || [ -n "$key" ]; do
    # Skip empty lines and comments
    [[ -z "$key" || "$key" =~ ^[[:space:]]*# ]] && continue
    
    # Trim whitespace
    key=$(echo "$key" | xargs)
    value=$(echo "$value" | xargs)
    
    # Skip empty keys
    [ -z "$key" ] && continue
    
    echo "  - $key"
    
    # Add in 1Password field format (text type)
    if [ -n "$value" ]; then
        FIELDS+=("$key[text]=$value")
    else
        FIELDS+=("$key[text]=")
    fi
    
    NOTE_CONTENT+="$key\n"
done < "$ENV_FILE"

echo ""
echo -e "${GREEN}🔐 Saving to 1Password...${NC}"

# Create Secure Note
CREATE_CMD="op item create --category='Secure Note' --title='$ITEM_TITLE' --vault='$VAULT_NAME'"

# Add fields
for field in "${FIELDS[@]}"; do
    CREATE_CMD+=" '$field'"
done

# Execute command
eval $CREATE_CMD > /dev/null

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Successfully saved!${NC}"
    echo ""
    echo -e "${GREEN}📋 Saved items:${NC}"
    op item get "$ITEM_TITLE" --vault "$VAULT_NAME" --format json | jq -r '.fields[] | select(.label != "notesPlain") | "  - \(.label)"'
    echo ""
    echo -e "${YELLOW}💡 Verify: op item get '$ITEM_TITLE' --vault '$VAULT_NAME'${NC}"
else
    echo -e "${RED}❌ Error occurred while saving.${NC}"
    exit 1
fi

