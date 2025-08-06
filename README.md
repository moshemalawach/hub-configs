# Continue Hub Configs

This monorepo contains all Continue Hub configurations for publishing blocks and assistants to [hub.continue.dev](https://hub.continue.dev), with automated model catalog management and updates.

## Structure

```
hub-configs/
├── .github/workflows/
│   ├── publish.yml              # Automated publishing workflow
│   └── update-providers.yml     # Nightly model catalog updates
├── providers/                   # All provider configurations
│   ├── ollama/
│   │   ├── gen-blocks.py        # Model definition generator
│   │   ├── blocks/
│   │   │   ├── public/         # Generated model blocks
│   │   │   └── private/        # Private blocks  
│   │   └── assistants/
│   │       ├── public/         # Public assistants
│   │       └── private/        # Private assistants
│   └── lmstudio/
│       ├── gen-blocks.py        # Model definition generator
│       ├── blocks/
│       └── assistants/
├── scripts/                     # Automation scripts
│   ├── migrate-provider.sh      # Helper script for migrating providers
│   ├── update-*-models.sh       # Update models from provider catalogs
│   ├── check-*-outdated.sh      # Check for outdated models
│   └── commit-provider-changes.sh # Git workflow automation
├── Makefile                     # Development workflow commands
└── README.md
```

## Quick Start

### Model Catalog Management

```bash
# Show all available commands
make help

# Update all providers from their catalogs
make update

# Check for outdated models
make check

# Remove outdated models automatically
make clean

# Complete workflow: update → clean → regenerate → commit
make full-update
```

## How It Works

### Automated Model Updates
The system automatically manages model catalogs through:

1. **Nightly Updates**: GitHub Action runs at 2 AM UTC to check for model changes
2. **Provider Discovery**: Auto-discovers all providers in `providers/` directory  
3. **Model Synchronization**: Fetches latest models from provider APIs (LMStudio, Ollama, etc.)
4. **Outdated Cleanup**: Removes models no longer available from providers
5. **YAML Generation**: Updates block configuration files automatically
6. **PR Creation**: Creates separate PRs per provider for human review

### Automatic Publishing
When you push changes to any provider directory, GitHub Actions automatically:

1. **Detects** which provider directories changed
2. **Creates parallel jobs** for each changed provider using matrix strategy  
3. **Publishes** the blocks/assistants to `hub.continue.dev/{provider}/`

### Provider Slugs
The directory name under `providers/` becomes the owner slug:
- `providers/ollama/` → publishes to `hub.continue.dev/ollama/`
- `providers/lmstudio/` → publishes to `hub.continue.dev/lmstudio/`

### File Structure
Each provider follows this structure:
- `blocks/public/*.yaml` → Public blocks
- `blocks/private/*.yaml` → Private blocks  
- `assistants/public/*.yaml` → Public assistants
- `assistants/private/*.yaml` → Private assistants

The YAML filename (without `.yaml`) becomes the block/assistant slug.

## Adding a New Provider

### Option 1: Migrate Existing Repo
```bash
# Use the migration script
./scripts/migrate-provider.sh PROVIDER_NAME

# Example:
./scripts/migrate-provider.sh openai
```

### Option 2: Manual Setup
```bash
# Create provider directory
mkdir -p providers/NEW_PROVIDER/{blocks/{public,private},assistants/{public,private}}

# Add your YAML files
# providers/NEW_PROVIDER/blocks/public/my-model.yaml
```

## Testing Changes

1. **Make changes** to any provider directory
2. **Push to main branch** 
3. **Check Actions tab** to see the workflow run
4. **Verify** at `hub.continue.dev/{provider}/{block-name}`

## Workflow Details

The GitHub Actions workflow (`.github/workflows/publish.yml`):

- **Triggers**: On pushes to main branch with changes in `providers/`
- **Change Detection**: Uses `git diff` to find changed provider directories
- **Matrix Strategy**: Runs parallel jobs for each changed provider
- **Publishing**: Uses `continuedev/continue-publish-action@v1`

### Environment Variables
- `CONTINUE_API_KEY`: Secret for authenticating with Continue API

### Supported Visibility Levels
- `public`: Visible to everyone
- `private`: Only visible to you
- `organization`: Visible to your organization

## Migrated Providers

- ✅ **ollama** (from `ollama-continue-hub`)
- ✅ **lmstudio** (from `lmstudio-continue-hub`)

## Migration Status

This monorepo currently contains **2 providers** migrated from individual repos. The original repos remain active until publishing is confirmed working from this monorepo.

### Next Steps
1. Test publishing workflow with current providers
2. Migrate additional public providers
3. Handle private provider access control
4. Archive old individual repos