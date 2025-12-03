#!/bin/bash

# Export environment variables from 1Password Secure Note to .env file
# Usage: ./sync-1password-to-env.sh <vault_name> <item_title> <output_env_file>

set -e

# Color definitions
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Argument validation
if [ "$#" -lt 3 ]; then
    echo -e "${RED}❌ Usage: $0 <vault_name> <item_title> <output_env_file>${NC}"
    echo -e "${YELLOW}Example: $0 'Private' 'Data Pipeline Payment Consumer - PROD' .env.prod${NC}"
    exit 1
fi

VAULT_NAME="$1"
ITEM_TITLE="$2"
OUTPUT_FILE="$3"

# Check if 1Password CLI is installed
if ! command -v op &> /dev/null; then
    echo -e "${RED}❌ 1Password CLI (op) is not installed.${NC}"
    echo -e "${YELLOW}Install: brew install 1password-cli${NC}"
    exit 1
fi

# Check if jq is installed
if ! command -v jq &> /dev/null; then
    echo -e "${RED}❌ jq is not installed.${NC}"
    echo -e "${YELLOW}Install: brew install jq${NC}"
    exit 1
fi

# Check 1Password sign-in status
if ! op account list &> /dev/null; then
    echo -e "${YELLOW}🔐 Sign-in to 1Password required...${NC}"
    eval $(op signin)
fi

echo -e "${GREEN}✅ 1Password CLI ready${NC}"
echo -e "${YELLOW}🗄️  Vault: $VAULT_NAME${NC}"
echo -e "${YELLOW}📝 Item title: $ITEM_TITLE${NC}"
echo -e "${YELLOW}📄 Output file: $OUTPUT_FILE${NC}"
echo ""

# Check if output file already exists
if [ -f "$OUTPUT_FILE" ]; then
    echo -e "${YELLOW}⚠️  File '$OUTPUT_FILE' already exists.${NC}"
    read -p "Overwrite? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${RED}❌ Operation cancelled.${NC}"
        exit 1
    fi
fi

# Retrieve item from 1Password
echo -e "${GREEN}🔐 Retrieving from 1Password...${NC}"

ITEM_JSON=$(op item get "$ITEM_TITLE" --vault "$VAULT_NAME" --format json 2>/dev/null)

if [ -z "$ITEM_JSON" ]; then
    echo -e "${RED}❌ Item '$ITEM_TITLE' not found.${NC}"
    exit 1
fi

# Create environment variable file
echo "# Generated from 1Password: $ITEM_TITLE" > "$OUTPUT_FILE"
echo "# Vault: $VAULT_NAME" >> "$OUTPUT_FILE"
echo "# Generated at: $(date '+%Y-%m-%d %H:%M:%S')" >> "$OUTPUT_FILE"
echo "" >> "$OUTPUT_FILE"

# Extract and save fields
echo "$ITEM_JSON" | jq -r '.fields[] | select(.label != "notesPlain") | "\(.label)=\(.value // "")"' >> "$OUTPUT_FILE"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Successfully saved!${NC}"
    echo ""
    echo -e "${GREEN}📋 Saved environment variables:${NC}"
    cat "$OUTPUT_FILE" | grep -v '^#' | grep -v '^$' | while IFS='=' read -r key value; do
        echo "  - $key"
    done
    echo ""
    echo -e "${YELLOW}💡 File location: $OUTPUT_FILE${NC}"
    echo -e "${YELLOW}⚠️  Warning: This file contains sensitive information. Add it to .gitignore!${NC}"
else
    echo -e "${RED}❌ Error occurred while saving.${NC}"
    exit 1
fi

