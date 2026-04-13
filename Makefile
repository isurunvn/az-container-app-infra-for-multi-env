# Makefile for Terraform Azure Spring Boot Template with Multi-Environment Support

.PHONY: help init plan apply destroy validate fmt clean logs tail output state refresh shell scale-up scale-down env-init env-plan env-apply env-destroy

# Default environment
ENV ?= dev

# Terraform variables file path
TFVARS_FILE := environments/$(ENV)/terraform.$(ENV).tfvars
TF_DIR := .

# Color output
GREEN := \033[0;32m
YELLOW := \033[1;33m
NC := \033[0m # No Color

help:
	@echo "Available commands:"
	@echo ""
	@echo "$(YELLOW)Environment Management (specify ENV=dev|uat|prod):$(NC)"
	@echo "  make env-init ENV=dev       - Initialize Terraform for environment"
	@echo "  make env-plan ENV=prod      - Plan changes for environment"
	@echo "  make env-apply ENV=prod     - Apply changes for environment"
	@echo "  make env-destroy ENV=dev    - Destroy resources for environment"
	@echo ""
	@echo "$(YELLOW)General Commands (uses current/default environment):$(NC)"
	@echo "  make init                   - Initialize Terraform (current env)"
	@echo "  make plan                   - Generate execution plan (current env)"
	@echo "  make apply                  - Apply configuration (current env)"
	@echo "  make destroy                - Destroy resources (current env)"
	@echo ""
	@echo "$(YELLOW)Utility Commands:$(NC)"
	@echo "  make validate               - Validate Terraform files"
	@echo "  make fmt                    - Format Terraform files"
	@echo "  make clean                  - Clean Terraform cache"
	@echo "  make logs ENV=dev           - Show application logs"
	@echo "  make tail ENV=dev           - Stream application logs"
	@echo "  make output ENV=dev         - Show Terraform outputs"
	@echo "  make state ENV=dev          - Show Terraform state"
	@echo "  make refresh ENV=dev        - Refresh Terraform state"
	@echo "  make shell ENV=dev          - Connect to Container App shell"
	@echo "  make scale-up ENV=dev       - Scale up replicas"
	@echo "  make scale-down ENV=dev     - Scale down replicas"
	@echo ""
	@echo "$(YELLOW)Examples:$(NC)"
	@echo "  make env-plan ENV=dev       # Plan for dev environment"
	@echo "  make env-apply ENV=prod     # Deploy to prod"
	@echo "  make logs ENV=uat           # View uat app logs"

# Environment-aware commands
env-init:
	@echo "$(GREEN)Initializing Terraform for $(ENV) environment...$(NC)"
	@if [ ! -f "$(TFVARS_FILE)" ]; then \
		echo "Error: $(TFVARS_FILE) not found"; \
		exit 1; \
	fi
	terraform init -backend-config="key=$(ENV).tfstate"

env-plan:
	@echo "$(GREEN)Planning changes for $(ENV) environment...$(NC)"
	@if [ ! -f "$(TFVARS_FILE)" ]; then \
		echo "Error: $(TFVARS_FILE) not found"; \
		exit 1; \
	fi
	terraform plan -var-file="$(TFVARS_FILE)" -out=tfplan.$(ENV)

env-apply:
	@echo "$(GREEN)Applying configuration for $(ENV) environment...$(NC)"
	@if [ ! -f "tfplan.$(ENV)" ]; then \
		echo "Error: tfplan.$(ENV) not found. Run 'make env-plan ENV=$(ENV)' first"; \
		exit 1; \
	fi
	terraform apply tfplan.$(ENV)

env-destroy:
	@echo "$(YELLOW)WARNING: This will destroy all resources in $(ENV) environment!$(NC)"
	@read -p "Are you sure? Type '$(ENV)' to confirm: " confirm; \
	if [ "$$confirm" = "$(ENV)" ]; then \
		terraform destroy -var-file="$(TFVARS_FILE)"; \
	else \
		echo "Destruction cancelled"; \
	fi

# Generic commands (use current environment or default tfvars)
init:
	terraform init

plan:
	terraform plan -out=tfplan

apply: plan
	terraform apply tfplan

destroy:
	terraform destroy

validate:
	terraform validate
	terraform fmt -check -recursive

fmt:
	terraform fmt -recursive

clean:
	rm -rf .terraform/
	rm -f tfplan*
	rm -f .terraform.lock.hcl

logs:
	@RG=$$(terraform output -var-file="$(TFVARS_FILE)" -raw resource_group_name 2>/dev/null || terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	echo "$(GREEN)Fetching logs for $(ENV) environment...$(NC)"; \
	az containerapp logs show -n $$CONTAINER_APP -g $$RG --tail 100

tail:
	@RG=$$(terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	echo "$(GREEN)Streaming logs for $(ENV) environment (Ctrl+C to exit)...$(NC)"; \
	az containerapp logs show -n $$CONTAINER_APP -g $$RG --tail 100 --follow

output:
	@terraform output -var-file="$(TFVARS_FILE)" 2>/dev/null || terraform output

state:
	terraform state list

refresh:
	terraform refresh

# Useful for debugging - connects to Container App shell
shell:
	@RG=$$(terraform output -raw resource_group_name); \
	CONTAINER_APP=$$(terraform output -raw container_app_id | xargs basename); \
	echo "$(GREEN)Connecting to Container App shell for $(ENV) environment...$(NC)"; \
	az containerapp exec -n $$CONTAINER_APP -g $$RG

# Scale application replicas
scale-up:
	@echo "$(YELLOW)Scaling to max replicas for $(ENV) environment...$(NC)"; \
	terraform apply -var-file="$(TFVARS_FILE)" -var="min_replicas=2" -auto-approve

scale-down:
	@echo "$(YELLOW)Scaling to min replicas for $(ENV) environment...$(NC)"; \
	terraform apply -var-file="$(TFVARS_FILE)" -var="min_replicas=1" -var="max_replicas=1" -auto-approve
