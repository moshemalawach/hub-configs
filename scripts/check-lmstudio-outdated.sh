#!/bin/bash

# Script to check for outdated LMStudio models by comparing gen-blocks.py against current LMStudio catalog
# This script identifies models that are defined locally but no longer available on https://lmstudio.ai/models
# Use --do-it flag to automatically remove outdated models

set -e

cd "$(dirname "$0")/../providers/lmstudio"

DO_IT=false
if [[ "$1" == "--do-it" ]]; then
    DO_IT=true
    echo "🔧 Checking for outdated LMStudio models and removing them..."
else
    echo "🔍 Checking for outdated LMStudio models..."
fi

# Base prompt for checking outdated models
PROMPT='TASK: Check for outdated LMStudio models by comparing local definitions with current catalog

STEPS:
1. Read the current providers/lmstudio/gen-blocks.py file to extract all currently defined models
2. Fetch https://lmstudio.ai/models and extract all currently available models with their names
3. Compare the two lists to identify models that are:
   - Defined locally but no longer available on LMStudio (OUTDATED MODELS)
   - Available on LMStudio but not defined locally (MISSING MODELS - for reference)

4. Generate a clear report showing:
   - Count of outdated models found
   - List of outdated models with provider/model format (e.g., "qwen/qwen3-old-model")
   - Count of missing models (optional info)
   - Summary recommendations

OUTPUT FORMAT:
=== OUTDATED LMSTUDIO MODELS REPORT ===

🚨 OUTDATED MODELS (defined locally but not available on LMStudio):
- provider/model-name-1
- provider/model-name-2
...

📊 SUMMARY:
- X outdated models found
- Y models still valid
- Z new models available (not tracked locally)

RECOMMENDATIONS:
- Remove outdated model definitions from gen-blocks.py
- Consider adding newly available models

CONSTRAINTS:
- Focus on identifying models that are no longer available
- Provide actionable information for cleanup'

# Add removal instructions if --do-it is specified
if [[ "$DO_IT" == "true" ]]; then
    PROMPT="$PROMPT

ADDITIONAL INSTRUCTION:
After generating the report, AUTOMATICALLY REMOVE all outdated models from gen-blocks.py:
- Remove entire model entries from the models dictionary
- Clean up any empty provider sections if all models are removed
- Preserve file structure and formatting
- Update the auto-update comment with current timestamp
- Only remove models confirmed unavailable on LMStudio"
else
    PROMPT="$PROMPT
- Do not modify any files, only report findings"
fi

PROMPT="$PROMPT
- Be precise about model name matching"

cn --silent --print --auto "$PROMPT"

# Clean up temporary files created by cn CLI
echo "🧹 Cleaning up temporary files..."
rm -f compare_models.py refined_compare.py extract_models*.py comparison_analysis.py extract_models_analysis.py

echo "✅ Outdated model check completed"