#!/bin/bash

# Script to automatically update LMStudio models using cn (Continue CLI)
# This script uses cn to scrape https://lmstudio.ai/models and update gen-blocks.py

set -e

cd "$(dirname "$0")/../providers/lmstudio"

echo "🔄 Updating LMStudio models using cn..."

cn --silent --print --auto 'TASK: Update the gen-blocks.py script with current models from LMStudio

STEPS:
1. Read the current providers/lmstudio/gen-blocks.py file to understand existing models
2. Fetch https://lmstudio.ai/models and extract all available models with their names and sizes
3. Compare scraped models with existing models to identify NEW models only
4. For NEW models not in the current file:
   - Research each new model to determine its actual capabilities
   - Look up model documentation, papers, or descriptions to understand:
     * Does it support function calling? (add tool_use capability)
     * Does it support vision/multimodal input? (add image_input capability)
     * What is its parameter size? (affects autocomplete role)

5. Map new models using ONLY valid Continue configuration values:

VALID ROLES:
- chat (all models)
- edit (all models)
- apply (all models) 
- autocomplete (only models <10B parameters)
- embed (only embedding models)
- summarize (optional)

VALID CAPABILITIES:
- tool_use (only if model explicitly supports function calling)
- image_input (only if model supports vision/multimodal)

6. Assignment rules for new models:
   - All models: [chat, edit, apply]
   - Small models (<10B): add autocomplete
   - Research-confirmed function calling: add tool_use capability
   - Research-confirmed vision/multimodal: add image_input capability

7. ONLY if new models were found and added:
   - Increment DEFAULT_VERSION (minor version)
   - Update auto-update comment
   - Write updated gen-blocks.py

8. If no new models found, do not modify the file

CRITICAL CONSTRAINTS:
- ONLY add NEW models not already in the file
- ONLY use valid Continue roles/capabilities listed above
- Research new models to determine actual capabilities
- Do not increment version if no changes made
- Keep existing models and structure unchanged
- Script must be idempotent

Focus on researching new models and only making changes when new models are actually found.'

# Clean up temporary files created by cn CLI
echo "🧹 Cleaning up temporary files..."
rm -f compare_models.py refined_compare.py extract_models*.py comparison_analysis.py extract_models_analysis.py

echo "✅ LMStudio models updated successfully"
echo "ℹ️  Run ./gen-blocks.py to regenerate YAML files"