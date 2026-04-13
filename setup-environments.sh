#!/bin/bash
# Setup script to configure environments
# This script helps validate and prepare environment configurations

set -e

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}=== Multi-Environment Setup Validator ===${NC}"
echo ""

# Check environment files
echo "Checking environment configurations..."
echo ""

for env in dev uat prod; do
    tfvars_file="environments/$env/terraform.$env.tfvars"
    backend_file="environments/$env/backend.tf"

    if [ -f "$tfvars_file" ]; then
        echo -e "${GREEN}✓${NC} Found: $tfvars_file"

        # Extract key values
        app_name=$(grep "^app_name" "$tfvars_file" | awk -F '"' '{print $2}')
        replicas=$(grep "^min_replicas\|^max_replicas" "$tfvars_file")
        cpu=$(grep "^container_cpu" "$tfvars_file" | awk -F '"' '{print $2}')
        memory=$(grep "^container_memory" "$tfvars_file" | awk -F '"' '{print $2}')

        echo "    App Name: $app_name"
        echo "    Container: $cpu CPU, $memory Memory"
        echo "    $replicas" | sed 's/^/    /'
    else
        echo -e "${RED}✗${NC} Missing: $tfvars_file"
    fi

    if [ -f "$backend_file" ]; then
        echo -e "${GREEN}✓${NC} Found: $backend_file"
    else
        echo -e "${RED}✗${NC} Missing: $backend_file"
    fi

    echo ""
done

# Check if Makefile supports environments
if grep -q "ENV ?=" Makefile; then
    echo -e "${GREEN}✓${NC} Makefile has multi-environment support"
else
    echo -e "${RED}✗${NC} Makefile missing multi-environment support"
fi

# Check if deploy script exists
if [ -f "deploy.sh" ]; then
    echo -e "${GREEN}✓${NC} Found: deploy.sh"
else
    echo -e "${RED}✗${NC} Missing: deploy.sh"
fi

echo ""
echo -e "${YELLOW}=== Setup Validation Complete ===${NC}"
echo ""
echo "Next steps:"
echo "1. Update credentials in each environment tfvars file"
echo "2. Run: ./deploy.sh dev init"
echo "3. Run: ./deploy.sh dev plan"
echo "4. Review the plan and run: ./deploy.sh dev apply"
echo ""
