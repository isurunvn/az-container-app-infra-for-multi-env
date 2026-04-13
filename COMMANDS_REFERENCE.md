# Commands Reference Guide

Quick reference for all available commands across environments.

## Using deploy.sh (Recommended)

```bash
# Initialize environment
./deploy.sh dev init
./deploy.sh uat init
./deploy.sh prod init

# Plan changes
./deploy.sh dev plan
./deploy.sh uat plan
./deploy.sh prod plan

# Apply configuration
./deploy.sh dev apply
./deploy.sh uat apply
./deploy.sh prod apply

# Destroy environment
./deploy.sh dev destroy
./deploy.sh uat destroy
./deploy.sh prod destroy

# View outputs
./deploy.sh dev output
./deploy.sh uat output
./deploy.sh prod output

# View logs
./deploy.sh dev logs
./deploy.sh uat logs
./deploy.sh prod logs

# Stream logs (Ctrl+C to exit)
./deploy.sh dev tail
./deploy.sh uat tail
./deploy.sh prod tail

# Show state
./deploy.sh dev state
./deploy.sh uat state
./deploy.sh prod state

# Refresh state
./deploy.sh dev refresh
./deploy.sh uat refresh
./deploy.sh prod refresh
```

## Using Makefile

```bash
# Initialize (ENV=dev|uat|prod)
make env-init ENV=dev

# Plan
make env-plan ENV=uat

# Apply
make env-apply ENV=prod

# Destroy
make env-destroy ENV=dev

# View outputs
make output ENV=uat

# View logs
make logs ENV=prod

# Stream logs
make tail ENV=dev

# Show state
make state ENV=uat

# Refresh state
make refresh ENV=prod

# Validate Terraform
make validate

# Format Terraform files
make fmt

# Clean cache
make clean

# Scale operations
make scale-up ENV=prod    # Increase min replicas
make scale-down ENV=dev   # Decrease to 1 replica

# Help
make help
```

## Docker and ACR Operations

```bash
# Build and push using helper script
./build-and-push.sh myacr springboot-app 1.0.0

# Manual build
docker build -t springboot-app:1.0.0 .

# Manual tag for ACR
docker tag springboot-app:1.0.0 myacr.azurecr.io/springboot-app:1.0.0

# Login to ACR
az acr login --name myacr

# Push to ACR
docker push myacr.azurecr.io/springboot-app:1.0.0

# List images in ACR
az acr repository list --name myacr
```

## Terraform Common Commands

```bash
# Validate configuration (run in root or environment directory)
terraform validate

# Format files
terraform fmt -recursive

# Show current state
terraform state list

# Show specific resource
terraform state show azurerm_container_app.app

# Show outputs
terraform output

# Show specific output
terraform output container_app_url

# Refresh state
terraform refresh

# Unlock stuck state (use with caution!)
terraform force-unlock LOCK_ID_HERE
```

## Azure CLI Commands

### Container Apps

```bash
# List all container apps
az containerapp list --resource-group my-springboot-dev-rg

# View container app details
az containerapp show -n my-springboot-app-dev -g my-springboot-dev-rg

# View logs
az containerapp logs show -n my-springboot-app-dev -g my-springboot-dev-rg --tail 100

# Stream logs
az containerapp logs show -n my-springboot-app-dev -g my-springboot-dev-rg --follow

# Update container image (alternative to Terraform)
az containerapp update \
  -n my-springboot-app-dev \
  -g my-springboot-dev-rg \
  --image myacr.azurecr.io/springboot-app:2.0.0

# Shell access
az containerapp exec -n my-springboot-app-dev -g my-springboot-dev-rg
```

### PostgreSQL Flexible Server

```bash
# List PostgreSQL servers
az postgres flexible-server list --resource-group my-springboot-dev-rg

# Show server details
az postgres flexible-server show \
  -n my-springboot-app-postgres \
  -g my-springboot-dev-rg

# List databases
az postgres flexible-server db list \
  --server-name my-springboot-app-postgres \
  --resource-group my-springboot-dev-rg

# Create backup
az postgres flexible-server backup create \
  -n my-springboot-app-postgres \
  -g my-springboot-dev-rg

# List backups
az postgres flexible-server backup list \
  -n my-springboot-app-postgres \
  -g my-springboot-dev-rg

# Connection string
az postgres flexible-server connection-string show \
  -s my-springboot-app-postgres \
  --client-type java
```

### Resource Groups

```bash
# List all resource groups
az group list --output table

# Show resource group
az group show -n my-springboot-dev-rg

# List resources in group
az resource list --resource-group my-springboot-dev-rg

# Delete entire resource group (deletes all resources)
az group delete -n my-springboot-dev-rg --yes
```

### Virtual Networks

```bash
# List virtual networks
az network vnet list --resource-group my-springboot-dev-rg

# List subnets
az network vnet subnet list \
  --vnet-name my-springboot-app-dev-vnet \
  --resource-group my-springboot-dev-rg

# Show subnet details
az network vnet subnet show \
  --vnet-name my-springboot-app-dev-vnet \
  --name my-springboot-app-dev-container-subnet \
  --resource-group my-springboot-dev-rg
```

### Monitoring

```bash
# List Application Insights
az monitor app-insights component list --resource-group my-springboot-dev-rg

# Get instrumentation key
az monitor app-insights component show \
  -g my-springboot-dev-rg \
  --query instrumentationKey \
  -o tsv

# Query logs from Log Analytics
az monitor log-analytics workspace show \
  -g my-springboot-dev-rg \
  -n my-springboot-app-dev-law
```

## Multi-Environment Workflows

### Deploy New Version to All Environments

```bash
# 1. Build and push new version
./build-and-push.sh myacr springboot-app 2.0.0

# 2. Deploy to dev
sed -i 's|container_image.*|container_image = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/dev/terraform.dev.tfvars
./deploy.sh dev apply
./deploy.sh dev logs

# 3. Deploy to UAT
sed -i 's|container_image.*|container_image = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/uat/terraform.uat.tfvars
./deploy.sh uat apply
./deploy.sh uat logs

# 4. Deploy to prod
sed -i 's|container_image.*|container_image = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/prod/terraform.prod.tfvars
./deploy.sh prod apply
./deploy.sh prod logs
```

### Health Check All Environments

```bash
#!/bin/bash
for env in dev uat prod; do
  echo "=== $env ==="
  ./deploy.sh $env output | grep "container_app_url\|postgres_server_fqdn"
  ./deploy.sh $env logs | tail -5
  echo ""
done
```

### Scale All Environments Up

```bash
for env in dev uat prod; do
  make scale-up ENV=$env
done
```

### Scale All Environments Down

```bash
for env in dev uat prod; do
  make scale-down ENV=$env
done
```

### Backup All Databases

```bash
for env in dev uat prod; do
  echo "Backing up $env database..."
  RG=$(grep "resource_group_name" environments/$env/terraform.$env.tfvars | awk -F '"' '{print $2}')
  APP=$(grep "app_name" environments/$env/terraform.$env.tfvars | awk -F '"' '{print $2}')
  
  az postgres flexible-server backup create \
    -n ${APP}-postgres \
    -g $RG
done
```

## Environment-Specific URLs

After deployment, get URLs with:

```bash
# Dev
./deploy.sh dev output | grep container_app_url

# UAT
./deploy.sh uat output | grep container_app_url

# Prod
./deploy.sh prod output | grep container_app_url
```

## Troubleshooting Commands

```bash
# Check setup is valid
./setup-environments.sh

# Validate all environments
for env in dev uat prod; do
  echo "Validating $env..."
  cd environments/$env
  terraform validate
  cd ../..
done

# Check tfvars files are readable
for env in dev uat prod; do
  echo "Checking $env config..."
  cat environments/$env/terraform.$env.tfvars | grep -E "^(app_name|container_image|min_replicas|max_replicas|postgres_sku)"
done

# Force unlock all environments
for env in dev uat prod; do
  echo "Checking $env state..."
  cd environments/$env
  terraform state list 2>&1 | head -1
  cd ../..
done
```

## Useful Aliases

Add these to your `.bashrc` or `.zshrc`:

```bash
alias tfdev='./deploy.sh dev'
alias tfuat='./deploy.sh uat'
alias tfprod='./deploy.sh prod'

alias tfplan-all='for env in dev uat prod; do ./deploy.sh $env plan; done'
alias tfapply-all='for env in dev uat prod; do ./deploy.sh $env apply; done'

alias logs-dev='make tail ENV=dev'
alias logs-uat='make tail ENV=uat'
alias logs-prod='make tail ENV=prod'

alias output-all='for env in dev uat prod; do echo "=== $env ==="; ./deploy.sh $env output | head -5; done'
```

Usage:
```bash
tfdev plan
tfuat apply
logs-prod
output-all
```

---

For detailed walkthroughs, see:
- [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) - Step-by-step deployment guide
- [README.md](README.md) - Full documentation
- [QUICKSTART.md](QUICKSTART.md) - Quick reference
