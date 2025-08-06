#!/bin/bash

# Script to detect provider changes and create commits/PRs
# This script auto-discovers providers, detects changes, and creates separate commits
# for non-YAML files (gen-blocks.py, etc.) and YAML block files

set -e

cd "$(dirname "$0")/.."

# Get current date for branch naming
DATE=$(date +%Y-%m-%d)

# Auto-discover providers
PROVIDERS=($(find providers -maxdepth 1 -type d -exec basename {} \; | grep -v "^providers$" | sort))

if [ ${#PROVIDERS[@]} -eq 0 ]; then
    echo "❌ No providers found in providers/ directory"
    exit 1
fi

echo "🔍 Found ${#PROVIDERS[@]} providers: ${PROVIDERS[*]}"

# Function to create commits for a provider
commit_provider_changes() {
    local provider=$1
    local provider_path="providers/$provider"
    
    echo "🔍 Checking changes in $provider..."
    
    # Check if provider directory has any changes (either unstaged or staged)
    local has_unstaged_changes=false
    local has_staged_changes=false
    
    if ! git diff --quiet -- "$provider_path" 2>/dev/null; then
        has_unstaged_changes=true
    fi
    
    if ! git diff --cached --quiet -- "$provider_path" 2>/dev/null; then
        has_staged_changes=true
    fi
    
    if [ "$has_unstaged_changes" = true ] || [ "$has_staged_changes" = true ]; then
        echo "✅ Found changes in $provider"
        
        # Get lists of changed files (unstaged)
        local non_yaml_files=($(git diff --name-only -- "$provider_path" | grep -v '\.yaml$' || true))
        local yaml_files=($(git diff --name-only -- "$provider_path" | grep '\.yaml$' || true))
        
        # Add staged files too
        local staged_non_yaml=($(git diff --cached --name-only -- "$provider_path" | grep -v '\.yaml$' || true))
        local staged_yaml=($(git diff --cached --name-only -- "$provider_path" | grep '\.yaml$' || true))
        
        # Combine lists
        non_yaml_files=(${non_yaml_files[@]} ${staged_non_yaml[@]})
        yaml_files=(${yaml_files[@]} ${staged_yaml[@]})
        
        # Create branch for this provider if it doesn't exist
        local branch_name="update-$provider-$DATE"
        if ! git show-ref --verify --quiet refs/heads/$branch_name; then
            echo "🌿 Creating branch: $branch_name"
            git checkout -b "$branch_name"
        else
            echo "🌿 Switching to existing branch: $branch_name"
            git checkout "$branch_name"
        fi
        
        local commits_made=0
        
        # Commit non-YAML changes if any
        if [ ${#non_yaml_files[@]} -gt 0 ]; then
            echo "📝 Committing non-YAML changes for $provider..."
            
            # Add non-YAML files
            for file in "${non_yaml_files[@]}"; do
                if [ -f "$file" ]; then
                    git add "$file"
                    echo "  Added: $file"
                fi
            done
            
            # Create commit using cn to analyze changes and generate message
            cn --silent --print --auto "TASK: Analyze the git staged changes for $provider and create a conventional commit message

CONTEXT: 
- Provider: $provider
- Files changed: ${non_yaml_files[*]}
- These are non-YAML configuration files (gen-blocks.py, scripts, etc.)

INSTRUCTIONS:
1. Analyze the staged changes using 'git diff --cached'
2. Determine what type of changes were made (new models added, models removed, version updates, etc.)
3. Generate a conventional commit message in this format:
   chore($provider): {brief description of what changed}
   
   {optional body with more details}

EXAMPLES:
- chore(ollama): add 6 new models from library
- chore(lmstudio): remove 2 outdated models  
- chore(ollama): update model definitions and increment version

OUTPUT: Just the commit message, nothing else." > /tmp/commit_msg.txt
            
            # Make the commit
            git commit -F /tmp/commit_msg.txt
            commits_made=$((commits_made + 1))
            echo "✅ Committed non-YAML changes"
        fi
        
        # Commit YAML changes if any
        if [ ${#yaml_files[@]} -gt 0 ]; then
            echo "📝 Committing YAML block changes for $provider..."
            
            # Add YAML files
            for file in "${yaml_files[@]}"; do
                if [ -f "$file" ]; then
                    git add "$file"
                    echo "  Added: $file"
                fi
            done
            
            # Create commit using cn to analyze changes and generate message
            cn --silent --print --auto "TASK: Analyze the git staged YAML block file changes for $provider and create a conventional commit message

CONTEXT:
- Provider: $provider  
- Files changed: ${yaml_files[*]}
- These are YAML block configuration files

INSTRUCTIONS:
1. Analyze the staged YAML file changes using 'git diff --cached'
2. Determine what blocks were added, modified, or removed
3. Generate a conventional commit message in this format:
   chore($provider): {brief description of block changes}
   
   {optional body with more details}

EXAMPLES:
- chore(ollama): regenerate YAML blocks for new models
- chore(lmstudio): update YAML blocks after model cleanup
- chore(ollama): add YAML blocks for 6 new models

OUTPUT: Just the commit message, nothing else." > /tmp/commit_msg.txt
            
            # Make the commit  
            git commit -F /tmp/commit_msg.txt
            commits_made=$((commits_made + 1))
            echo "✅ Committed YAML block changes"
        fi
        
        if [ $commits_made -gt 0 ]; then
            echo "🎉 Made $commits_made commit(s) for $provider"
            return 0
        else
            echo "ℹ️  No changes to commit for $provider"
            # Switch back to main if we created a branch but made no commits
            git checkout main 2>/dev/null || git checkout master 2>/dev/null || true
            git branch -D "$branch_name" 2>/dev/null || true
            return 1
        fi
    else
        echo "ℹ️  No changes detected for $provider"
        return 1
    fi
}

# Process each provider
changed_providers=()
for provider in "${PROVIDERS[@]}"; do
    if commit_provider_changes "$provider"; then
        changed_providers+=("$provider")
    fi
done

# Clean up temp file
rm -f /tmp/commit_msg.txt

# Summary
if [ ${#changed_providers[@]} -gt 0 ]; then
    echo ""
    echo "🎉 SUMMARY: Processed changes for ${#changed_providers[@]} provider(s): ${changed_providers[*]}"
    echo "📋 Next steps:"
    echo "  1. Push branches to remote"
    echo "  2. Create PRs for human review"
    echo "  3. Use: git push -u origin update-{provider}-$DATE"
else
    echo ""
    echo "ℹ️  SUMMARY: No providers had changes to commit"
fi

# Switch back to main branch
git checkout main 2>/dev/null || git checkout master 2>/dev/null || true