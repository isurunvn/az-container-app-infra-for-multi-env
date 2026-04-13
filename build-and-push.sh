#!/bin/bash
# Script to build and push Docker image to Azure Container Registry

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
ACR_NAME="${1:-myacr}"
IMAGE_NAME="${2:-springboot-app}"
IMAGE_TAG="${3:-1.0.0}"
DOCKERFILE="${4:-./Dockerfile}"

echo -e "${YELLOW}=== Docker Image Build and Push to ACR ===${NC}"
echo "ACR Name: $ACR_NAME"
echo "Image Name: $IMAGE_NAME"
echo "Image Tag: $IMAGE_TAG"
echo "Dockerfile: $DOCKERFILE"
echo ""

# Check if Dockerfile exists
if [ ! -f "$DOCKERFILE" ]; then
    echo -e "${RED}Error: Dockerfile not found at $DOCKERFILE${NC}"
    exit 1
fi

# Check if Docker is running
if ! docker ps &> /dev/null; then
    echo -e "${RED}Error: Docker daemon is not running${NC}"
    exit 1
fi

# Check if Azure CLI is installed
if ! command -v az &> /dev/null; then
    echo -e "${RED}Error: Azure CLI is not installed${NC}"
    exit 1
fi

echo -e "${GREEN}Step 1: Building Docker image...${NC}"
docker build -t "${IMAGE_NAME}:${IMAGE_TAG}" -f "$DOCKERFILE" .

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Docker image built successfully${NC}"
else
    echo -e "${RED}✗ Failed to build Docker image${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Step 2: Tagging image for ACR...${NC}"
ACR_LOGIN_SERVER="${ACR_NAME}.azurecr.io"
docker tag "${IMAGE_NAME}:${IMAGE_TAG}" "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}"
docker tag "${IMAGE_NAME}:${IMAGE_TAG}" "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"

echo -e "${GREEN}✓ Image tagged as:${NC}"
echo "  - ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}"
echo "  - ${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"

echo ""
echo -e "${GREEN}Step 3: Logging in to ACR...${NC}"
az acr login --name "$ACR_NAME"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Successfully logged in to ACR${NC}"
else
    echo -e "${RED}✗ Failed to login to ACR${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}Step 4: Pushing image to ACR...${NC}"
docker push "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}"
docker push "${ACR_LOGIN_SERVER}/${IMAGE_NAME}:latest"

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Image pushed successfully${NC}"
else
    echo -e "${RED}✗ Failed to push image to ACR${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}=== Build and Push Complete ===${NC}"
echo ""
echo "Update your terraform.tfvars with:"
echo "container_image = \"${ACR_LOGIN_SERVER}/${IMAGE_NAME}:${IMAGE_TAG}\""
echo ""
echo "To deploy with Terraform:"
echo "  terraform init"
echo "  terraform plan"
echo "  terraform apply"
