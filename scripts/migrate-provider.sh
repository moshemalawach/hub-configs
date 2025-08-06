#!/bin/bash

# Script to migrate a provider's continue-hub repo into the monorepo
# Usage: ./migrate-provider.sh PROVIDER_NAME
# Example: ./migrate-provider.sh openai

set -e

if [ $# -ne 1 ]; then
    echo "Usage: $0 PROVIDER_NAME"
    echo "Example: $0 openai"
    exit 1
fi

PROVIDER="$1"
REPO_NAME="${PROVIDER}-continue-hub"
TEMP_DIR="temp-${PROVIDER}"

echo "Migrating ${REPO_NAME} to providers/${PROVIDER}/"

# Check if provider directory already exists
if [ -d "providers/${PROVIDER}" ]; then
    echo "Warning: providers/${PROVIDER} already exists. Remove it first or use a different name."
    exit 1
fi

# Create provider directory
mkdir -p "providers/${PROVIDER}"

# Clone the repo without .git directory
echo "Cloning continuedev/${REPO_NAME}..."
gh repo clone "continuedev/${REPO_NAME}" "${TEMP_DIR}"

# Copy all content except .git and .github
echo "Copying content to providers/${PROVIDER}/"
cp -r "${TEMP_DIR}"/* "providers/${PROVIDER}/"

# Clean up temporary directory
rm -rf "${TEMP_DIR}"

echo "✅ Successfully migrated ${REPO_NAME} to providers/${PROVIDER}/"
echo ""
echo "Next steps:"
echo "1. Review the migrated content in providers/${PROVIDER}/"
echo "2. Test the workflow by making a small change and pushing"
echo "3. Verify publishing works at hub.continue.dev/${PROVIDER}/"
echo "4. Archive the old ${REPO_NAME} repo when confirmed working"