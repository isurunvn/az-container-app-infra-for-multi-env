#!/bin/bash
# Deployment script for multi-environment Terraform setup
# Usage: ./deploy.sh <ENV> <COMMAND>
# Example: ./deploy.sh dev init
#          ./deploy.sh prod apply

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENVIRONMENTS=("dev" "uat" "prod")
COMMANDS=("init" "plan" "apply" "destroy" "output" "logs" "tail" "state" "refresh")

# Functions
show_usage() {
    echo -e "${BLUE}=== Terraform Multi-Environment Deploy Script ===${NC}"
    echo ""
    echo "Usage: $0 <ENVIRONMENT> <COMMAND> [options]"
    echo ""
    echo "Environments:"
    for env in "${ENVIRONMENTS[@]}"; do
        echo "  - $env"
    done
    echo ""
    echo "Commands:"
    for cmd in "${COMMANDS[@]}"; do
        echo "  - $cmd"
    done
    echo ""
    echo "Examples:"
    echo "  $0 dev init              # Initialize dev environment"
    echo "  $0 dev plan              # Plan changes for dev"
    echo "  $0 prod apply            # Deploy to production"
    echo "  $0 uat logs              # View UAT logs"
    echo "  $0 dev destroy           # Destroy dev environment"
    echo ""
}

validate_environment() {
    local env=$1
    for valid_env in "${ENVIRONMENTS[@]}"; do
        if [ "$env" = "$valid_env" ]; then
            return 0
        fi
    done
    echo -e "${RED}Invalid environment: $env${NC}"
    echo "Valid options: ${ENVIRONMENTS[*]}"
    exit 1
}

validate_command() {
    local cmd=$1
    for valid_cmd in "${COMMANDS[@]}"; do
        if [ "$cmd" = "$valid_cmd" ]; then
            return 0
        fi
    done
    echo -e "${RED}Invalid command: $cmd${NC}"
    echo "Valid options: ${COMMANDS[*]}"
    exit 1
}

check_environment_dir() {
    local env=$1
    local env_path="${SCRIPT_DIR}/environments/${env}"
    
    if [ ! -d "$env_path" ]; then
        echo -e "${RED}Environment directory not found: $env_path${NC}"
        exit 1
    fi
    
    if [ ! -f "${env_path}/terraform.${env}.tfvars" ]; then
        echo -e "${RED}Configuration file not found: ${env_path}/terraform.${env}.tfvars${NC}"
        exit 1
    fi
}

check_terraform() {
    if ! command -v terraform &> /dev/null; then
        echo -e "${RED}Terraform is not installed${NC}"
        exit 1
    fi
}

check_az_cli() {
    if ! command -v az &> /dev/null; then
        echo -e "${RED}Azure CLI is not installed${NC}"
        exit 1
    fi
}

run_tf_command() {
    local env=$1
    local cmd=$2
    local env_path="environments/${env}"
    local tfvars_file="${env_path}/terraform.${env}.tfvars"
    local tfplan_file="tfplan.${env}"
    
    case "$cmd" in
        init)
            echo -e "${GREEN}Initializing Terraform for $env environment...${NC}"
            cd "$env_path"
            terraform init -backend-config=backend.tf
            cd - > /dev/null
            echo -e "${GREEN}✓ Successfully initialized $env environment${NC}"
            ;;
            
        plan)
            echo -e "${GREEN}Planning changes for $env environment...${NC}"
            terraform plan -var-file="$tfvars_file" -out="$tfplan_file"
            echo -e "${GREEN}✓ Plan saved to $tfplan_file${NC}"
            ;;
            
        apply)
            if [ ! -f "$tfplan_file" ]; then
                echo -e "${RED}Plan file not found: $tfplan_file${NC}"
                echo -e "${YELLOW}Run '$0 $env plan' first${NC}"
                exit 1
            fi
            
            echo -e "${YELLOW}Applying configuration for $env environment...${NC}"
            terraform apply "$tfplan_file"
            rm -f "$tfplan_file"
            echo -e "${GREEN}✓ Successfully applied to $env${NC}"
            ;;
            
        destroy)
            echo -e "${RED}WARNING: This will destroy all resources in $env environment!${NC}"
            read -p "Type '$env' to confirm destruction: " confirm
            if [ "$confirm" = "$env" ]; then
                terraform destroy -var-file="$tfvars_file"
                echo -e "${GREEN}✓ Successfully destroyed $env environment${NC}"
            else
                echo -e "${YELLOW}Destruction cancelled${NC}"
            fi
            ;;
            
        output)
            echo -e "${GREEN}Outputs for $env environment:${NC}"
            terraform output -var-file="$tfvars_file" || terraform output
            ;;
            
        logs)
            echo -e "${GREEN}Fetching logs for $env environment...${NC}"
            RG=$(terraform output -raw resource_group_name 2>/dev/null || echo "unknown")
            CONTAINER_APP=$(terraform output -raw container_app_id 2>/dev/null | xargs basename || echo "unknown")
            if [ "$RG" != "unknown" ] && [ "$CONTAINER_APP" != "unknown" ]; then
                az containerapp logs show -n "$CONTAINER_APP" -g "$RG" --tail 100
            else
                echo -e "${RED}Unable to retrieve logs. Ensure environment is deployed.${NC}"
            fi
            ;;
            
        tail)
            echo -e "${GREEN}Streaming logs for $env environment (Ctrl+C to exit)...${NC}"
            RG=$(terraform output -raw resource_group_name 2>/dev/null || echo "unknown")
            CONTAINER_APP=$(terraform output -raw container_app_id 2>/dev/null | xargs basename || echo "unknown")
            if [ "$RG" != "unknown" ] && [ "$CONTAINER_APP" != "unknown" ]; then
                az containerapp logs show -n "$CONTAINER_APP" -g "$RG" --tail 100 --follow
            else
                echo -e "${RED}Unable to stream logs. Ensure environment is deployed.${NC}"
            fi
            ;;
            
        state)
            echo -e "${GREEN}Terraform state for $env environment:${NC}"
            terraform state list
            ;;
            
        refresh)
            echo -e "${GREEN}Refreshing Terraform state for $env environment...${NC}"
            terraform refresh -var-file="$tfvars_file"
            echo -e "${GREEN}✓ State refreshed${NC}"
            ;;
    esac
}

# Main script
if [ "$#" -lt 2 ]; then
    show_usage
    exit 1
fi

ENV=$1
COMMAND=$2

validate_environment "$ENV"
validate_command "$COMMAND"
check_terraform
check_environment_dir "$ENV"

if [[ "$COMMAND" == "logs" || "$COMMAND" == "tail" ]]; then
    check_az_cli
fi

cd "$SCRIPT_DIR"
run_tf_command "$ENV" "$COMMAND"
