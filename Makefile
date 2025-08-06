.PHONY: help update check clean commit regen status list-providers validate diff reset full-update dry-run pr-ready
.DEFAULT_GOAL := help

# Auto-discover providers
PROVIDERS := $(shell find providers -maxdepth 1 -type d -exec basename {} \; | grep -v "^providers$$" | sort)
SCRIPTS_DIR := scripts

# Colors for output
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
BLUE := \033[0;34m
NC := \033[0m # No Color

help: ## Show this help message
	@echo "$(BLUE)Provider Management Makefile$(NC)"
	@echo "$(YELLOW)Discovered providers: $(PROVIDERS)$(NC)"
	@echo ""
	@echo "$(GREEN)Core Targets:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | grep -E '(update|check|clean|commit|regen).*##' | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(GREEN)Provider-Specific Targets:$(NC)"
	@for provider in $(PROVIDERS); do \
		echo "  $(GREEN)update-$$provider$(NC)     Update $$provider models"; \
		echo "  $(GREEN)check-$$provider$(NC)      Check $$provider for outdated models"; \
		echo "  $(GREEN)clean-$$provider$(NC)      Remove outdated $$provider models"; \
		echo "  $(GREEN)regen-$$provider$(NC)      Regenerate $$provider YAML files"; \
	done
	@echo ""
	@echo "$(GREEN)Workflow Targets:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | grep -E '(full-update|dry-run|pr-ready).*##' | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(GREEN)Utility Targets:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | grep -E '(status|list-providers|validate|diff|reset).*##' | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-15s$(NC) %s\n", $$1, $$2}'

# Core targets
update: ## Update all provider models from their catalogs
	@echo "$(BLUE)Updating all providers: $(PROVIDERS)$(NC)"
	@for provider in $(PROVIDERS); do \
		script="$(SCRIPTS_DIR)/update-$$provider-models.sh"; \
		if [ -f "$$script" ]; then \
			echo "$(GREEN)Updating $$provider...$(NC)"; \
			./$$script || echo "$(RED)Failed to update $$provider$(NC)"; \
		else \
			echo "$(YELLOW)No update script for $$provider$(NC)"; \
		fi; \
	done

check: ## Check all providers for outdated models (report only)
	@echo "$(BLUE)Checking all providers for outdated models$(NC)"
	@for provider in $(PROVIDERS); do \
		script="$(SCRIPTS_DIR)/check-$$provider-outdated.sh"; \
		if [ -f "$$script" ]; then \
			echo "$(GREEN)Checking $$provider...$(NC)"; \
			./$$script || echo "$(RED)Failed to check $$provider$(NC)"; \
		else \
			echo "$(YELLOW)No check script for $$provider$(NC)"; \
		fi; \
	done

clean: ## Remove outdated models from all providers
	@echo "$(BLUE)Cleaning outdated models from all providers$(NC)"
	@for provider in $(PROVIDERS); do \
		script="$(SCRIPTS_DIR)/check-$$provider-outdated.sh"; \
		if [ -f "$$script" ]; then \
			echo "$(GREEN)Cleaning $$provider...$(NC)"; \
			./$$script --do-it || echo "$(RED)Failed to clean $$provider$(NC)"; \
		else \
			echo "$(YELLOW)No check script for $$provider$(NC)"; \
		fi; \
	done

regen: ## Regenerate YAML files for all providers
	@echo "$(BLUE)Regenerating YAML files for all providers$(NC)"
	@for provider in $(PROVIDERS); do \
		if [ -f "providers/$$provider/gen-blocks.py" ]; then \
			echo "$(GREEN)Regenerating $$provider YAML files...$(NC)"; \
			cd "providers/$$provider" && python3 gen-blocks.py && cd ../..; \
		else \
			echo "$(YELLOW)No gen-blocks.py for $$provider$(NC)"; \
		fi; \
	done

commit: ## Create commits and branches for provider changes
	@echo "$(BLUE)Creating commits for provider changes$(NC)"
	@./$(SCRIPTS_DIR)/commit-provider-changes.sh

# Provider-specific target template
define PROVIDER_TARGETS
.PHONY: update-$(1) check-$(1) clean-$(1) regen-$(1)

update-$(1):
	@echo "$(GREEN)Updating $(1)...$(NC)"
	@script="$(SCRIPTS_DIR)/update-$(1)-models.sh"; \
	if [ -f "$$$$script" ]; then \
		./$$$$script; \
	else \
		echo "$(RED)No update script for $(1)$(NC)"; \
		exit 1; \
	fi

check-$(1):
	@echo "$(GREEN)Checking $(1) for outdated models...$(NC)"
	@script="$(SCRIPTS_DIR)/check-$(1)-outdated.sh"; \
	if [ -f "$$$$script" ]; then \
		./$$$$script; \
	else \
		echo "$(RED)No check script for $(1)$(NC)"; \
		exit 1; \
	fi

clean-$(1):
	@echo "$(GREEN)Cleaning outdated $(1) models...$(NC)"
	@script="$(SCRIPTS_DIR)/check-$(1)-outdated.sh"; \
	if [ -f "$$$$script" ]; then \
		./$$$$script --do-it; \
	else \
		echo "$(RED)No check script for $(1)$(NC)"; \
		exit 1; \
	fi

regen-$(1):
	@echo "$(GREEN)Regenerating $(1) YAML files...$(NC)"
	@if [ -f "providers/$(1)/gen-blocks.py" ]; then \
		cd "providers/$(1)" && python3 gen-blocks.py && cd ../..; \
	else \
		echo "$(RED)No gen-blocks.py for $(1)$(NC)"; \
		exit 1; \
	fi
endef

# Generate provider-specific targets
$(foreach provider,$(PROVIDERS),$(eval $(call PROVIDER_TARGETS,$(provider))))

# Workflow targets
full-update: ## Complete workflow: update → clean → regen → commit
	@echo "$(BLUE)Running full update workflow$(NC)"
	@$(MAKE) update
	@$(MAKE) clean  
	@$(MAKE) regen
	@$(MAKE) commit
	@echo "$(GREEN)Full update workflow completed!$(NC)"

dry-run: ## Run updates and checks without committing changes
	@echo "$(BLUE)Running dry-run (no commits)$(NC)"
	@$(MAKE) update
	@$(MAKE) clean
	@$(MAKE) regen
	@$(MAKE) status
	@echo "$(YELLOW)Dry-run completed. Review changes above.$(NC)"

pr-ready: ## Prepare branches for PR creation (full-update + push branches)
	@echo "$(BLUE)Preparing branches for PR creation$(NC)"
	@$(MAKE) full-update
	@echo "$(GREEN)Pushing branches to remote...$(NC)"
	@DATE=$$(date +%Y-%m-%d); \
	for provider in $(PROVIDERS); do \
		branch="update-$$provider-$$DATE"; \
		if git show-ref --verify --quiet refs/heads/$$branch; then \
			echo "$(GREEN)Pushing $$branch...$(NC)"; \
			git push -u origin $$branch || echo "$(RED)Failed to push $$branch$(NC)"; \
		fi; \
	done

# Utility targets
status: ## Show git status and provider change summary
	@echo "$(BLUE)Git Status:$(NC)"
	@git status --short
	@echo ""
	@echo "$(BLUE)Provider Changes:$(NC)"
	@for provider in $(PROVIDERS); do \
		if ! git diff --quiet -- "providers/$$provider" 2>/dev/null; then \
			echo "$(GREEN)$$provider: $(NC)has changes"; \
			git diff --stat -- "providers/$$provider" | sed 's/^/  /'; \
		fi; \
	done
	@echo ""
	@echo "$(BLUE)Branches:$(NC)"
	@git branch --list "update-*" 2>/dev/null || echo "  No update branches found"

list-providers: ## List all discovered providers
	@echo "$(BLUE)Discovered providers:$(NC)"
	@for provider in $(PROVIDERS); do \
		echo "  $(GREEN)$$provider$(NC)"; \
		echo "    Update script: $$([ -f "$(SCRIPTS_DIR)/update-$$provider-models.sh" ] && echo "$(GREEN)✓$(NC)" || echo "$(RED)✗$(NC)")"; \
		echo "    Check script:  $$([ -f "$(SCRIPTS_DIR)/check-$$provider-outdated.sh" ] && echo "$(GREEN)✓$(NC)" || echo "$(RED)✗$(NC)")"; \
		echo "    Gen script:    $$([ -f "providers/$$provider/gen-blocks.py" ] && echo "$(GREEN)✓$(NC)" || echo "$(RED)✗$(NC)")"; \
	done

validate: ## Validate YAML files and gen-blocks.py syntax
	@echo "$(BLUE)Validating provider configurations$(NC)"
	@for provider in $(PROVIDERS); do \
		echo "$(GREEN)Validating $$provider...$(NC)"; \
		if [ -f "providers/$$provider/gen-blocks.py" ]; then \
			python3 -m py_compile "providers/$$provider/gen-blocks.py" || echo "$(RED)Syntax error in $$provider/gen-blocks.py$(NC)"; \
		fi; \
		find "providers/$$provider/blocks/public" -name "*.yaml" -exec python3 -c "import yaml; yaml.safe_load(open('{}'))" \; 2>/dev/null || echo "$(RED)YAML validation failed for $$provider$(NC)"; \
	done

diff: ## Show detailed changes per provider
	@echo "$(BLUE)Provider Changes:$(NC)"
	@for provider in $(PROVIDERS); do \
		if ! git diff --quiet -- "providers/$$provider" 2>/dev/null; then \
			echo "$(GREEN)=== $$provider ====$(NC)"; \
			git diff --color=always -- "providers/$$provider"; \
			echo ""; \
		fi; \
	done

reset: ## Reset to main branch and clean up temporary branches
	@echo "$(BLUE)Resetting to main branch$(NC)"
	@git checkout main 2>/dev/null || git checkout master 2>/dev/null
	@echo "$(YELLOW)Cleaning up update branches...$(NC)"
	@git branch --list "update-*" | xargs -I {} git branch -D {} 2>/dev/null || true
	@echo "$(GREEN)Reset completed$(NC)"

cleanup: ## Remove temporary files created by cn CLI
	@echo "$(BLUE)Cleaning up temporary files$(NC)"
	@for provider in $(PROVIDERS); do \
		echo "$(GREEN)Cleaning $$provider...$(NC)"; \
		cd "providers/$$provider" && rm -f compare_models.py refined_compare.py extract_models*.py comparison_analysis.py extract_models_analysis.py && cd ../..; \
	done
	@echo "$(GREEN)Cleanup completed$(NC)"

# Development shortcuts
$(PROVIDERS): ## Quick access: make <provider> (equivalent to update-<provider>)
	@$(MAKE) update-$@