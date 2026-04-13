# Multi-Environment Deployment Guide

Complete guide for deploying your Spring Boot application to dev, uat, and prod environments on Azure.

## Table of Contents

1. [Initial Setup](#initial-setup)
2. [Development Environment](#development-environment)
3. [UAT Environment](#uat-environment)
4. [Production Environment](#production-environment)
5. [Application Updates](#application-updates)
6. [Monitoring and Maintenance](#monitoring-and-maintenance)
7. [Troubleshooting](#troubleshooting)

## Initial Setup

### Prerequisites

```bash
# Check Azure CLI is installed and authenticated
az login
az account show

# Check Terraform is installed
terraform version

# Check Docker is installed
docker --version

# Make scripts executable
chmod +x deploy.sh build-and-push.sh setup-environments.sh
```

### Validate Environment Configuration

```bash
# Run validation script
./setup-environments.sh

# Expected output:
# ✓ Found: environments/dev/terraform.dev.tfvars
# ✓ Found: environments/dev/backend.tf
# ✓ Found: environments/uat/terraform.uat.tfvars
# ... etc
```

### Build and Push Docker Image to ACR

```bash
# Build image
docker build -t springboot-app:1.0.0 .

# Create ACR if not exists
az acr create --resource-group my-rg --name myacr --sku Basic

# Push to ACR
chmod +x build-and-push.sh
./build-and-push.sh myacr springboot-app 1.0.0

# Output: Image pushed to myacr.azurecr.io/springboot-app:1.0.0
```

---

## Development Environment

### 1. Configure Dev Environment

```bash
# Edit dev configuration
nano environments/dev/terraform.dev.tfvars
```

Update these critical fields:

```hcl
resource_group_name      = "my-springboot-dev-rg"
location                 = "eastus"
app_name                 = "my-springboot-app-dev"
container_image          = "myacr.azurecr.io/springboot-app:1.0.0"
postgres_admin_username  = "devadmin"
postgres_admin_password  = "DevSecurePass123!@#"
```

### 2. Initialize Dev Environment

```bash
./deploy.sh dev init

# Or using Makefile
make env-init ENV=dev
```

**What this does:**
- Creates `.terraform/` directory
- Downloads Azure provider
- Configures state backend

### 3. Plan Dev Deployment

```bash
./deploy.sh dev plan

# Or using Makefile
make env-plan ENV=dev
```

**Review the plan output:**
- Look for expected resources (Container App, PostgreSQL, VNet, etc.)
- Verify resource names match your environment
- Check that no production resources are being created

### 4. Apply Dev Configuration

```bash
./deploy.sh dev apply

# Or using Makefile
make env-apply ENV=dev
```

**Deployment time:** ~5-10 minutes

**What gets created:**
- Resource Group (my-springboot-dev-rg)
- Virtual Network with subnets
- Container App with your Spring Boot image
- PostgreSQL Flexible Server database
- Application Insights and Log Analytics

### 5. Retrieve Dev Outputs

```bash
./deploy.sh dev output

# Or using Makefile
make output ENV=dev
```

**Key outputs to note:**
- `container_app_url` - Your application URL
- `postgres_server_fqdn` - Database server name

### 6. Test Dev Environment

```bash
# View application URL
./deploy.sh dev output | grep container_app_url

# Open in browser:
# https://my-springboot-app-dev.<region>.azurecontainerapps.io

# View logs
./deploy.sh dev logs

# Stream live logs (Ctrl+C to exit)
./deploy.sh dev tail
```

**Test scenarios:**
- Application loads successfully
- Can access API endpoints
- Database connectivity works
- Logs are being collected

---

## UAT Environment

### 1. Configure UAT Environment

```bash
# Edit UAT configuration
nano environments/uat/terraform.uat.tfvars
```

Update these fields (use UAT-specific values):

```hcl
resource_group_name      = "my-springboot-uat-rg"
location                 = "eastus"
app_name                 = "my-springboot-app-uat"
container_image          = "myacr.azurecr.io/springboot-app:1.0.0"
postgres_admin_username  = "uatadmin"
postgres_admin_password  = "UATSecurePass123!@#"
min_replicas             = 1
max_replicas             = 2  # UAT has 2 replicas for load testing
```

### 2. Deploy to UAT

```bash
# Initialize
./deploy.sh uat init

# Plan
./deploy.sh uat plan

# Review plan output carefully
# Apply
./deploy.sh uat apply
```

**Deployment time:** ~5-10 minutes

### 3. Configure UAT for Testing

```bash
# Retrieve UAT URL
./deploy.sh uat output | grep container_app_url

# Stream UAT logs during testing
make tail ENV=uat
```

### 4. Run UAT Tests

Perform user acceptance testing:
- Manual testing of all features
- Load testing with multiple replicas
- Database performance validation
- Security testing
- API integration testing

### 5. Monitor UAT Performance

```bash
# Check scaling behavior
make output ENV=uat | grep replica

# View UAT metrics
./deploy.sh uat logs

# Check database size
./deploy.sh uat output | grep postgres_server_fqdn
```

---

## Production Environment

### 1. Pre-Production Checklist

Before deploying to production, ensure:

- [ ] All UAT tests passed
- [ ] UAT sign-off received
- [ ] Security scanning completed
- [ ] Load testing successful
- [ ] Database migration scripts ready
- [ ] Backup strategy confirmed
- [ ] Monitoring alerts configured
- [ ] Rollback plan documented
- [ ] Change management approval obtained

### 2. Configure Production Environment

```bash
# Edit prod configuration
nano environments/prod/terraform.prod.tfvars
```

Update with production values:

```hcl
resource_group_name      = "my-springboot-prod-rg"
location                 = "eastus"
app_name                 = "my-springboot-app-prod"
container_image          = "myacr.azurecr.io/springboot-app:1.0.0"
postgres_admin_username  = "prodadmin"
postgres_admin_password  = "ProdSecurePass123!@#SecureValue"
min_replicas             = 2   # Production has 2-5 replicas for HA
max_replicas             = 5
postgres_sku             = "D_Standard_D2s_v3"  # Production-grade SKU
postgres_storage_mb      = 65536  # 64GB for production
```

### 3. Deploy to Production

```bash
# Initialize production environment
./deploy.sh prod init

# Plan production deployment
./deploy.sh prod plan

# IMPORTANT: Review plan output VERY carefully
# Check all resource names, SKUs, replicas, and database settings

# Apply production configuration
./deploy.sh prod apply
```

**Deployment time:** ~10-15 minutes

### 4. Production Verification

```bash
# Verify deployment
./deploy.sh prod output

# Check application is accessible
./deploy.sh prod output | grep container_app_url

# Test application
curl $(./deploy.sh prod output | grep container_app_url | awk -F '"' '{print $2}')

# Monitor logs
./deploy.sh prod logs

# Check replicas are running
make output ENV=prod | grep replica
```

### 5. Monitor Production

```bash
# Stream production logs (persistent monitoring)
make tail ENV=prod

# Set up Azure Alerts in Portal for:
# - Container App CPU > 80%
# - Container App memory > 80%
# - PostgreSQL CPU > 75%
# - PostgreSQL connections > 80%
```

---

## Application Updates

### Scenario: Deploy New Version to All Environments

```bash
# 1. Build and push new version
./build-and-push.sh myacr springboot-app 2.0.0

# 2. Update dev
sed -i 's|container_image.*|container_image          = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/dev/terraform.dev.tfvars

./deploy.sh dev plan
./deploy.sh dev apply
./deploy.sh dev logs
# Perform dev testing...

# 3. After dev testing, update UAT
sed -i 's|container_image.*|container_image          = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/uat/terraform.uat.tfvars

./deploy.sh uat plan
./deploy.sh uat apply
./deploy.sh uat logs
# Perform UAT testing...

# 4. After UAT approval, update prod
sed -i 's|container_image.*|container_image          = "myacr.azurecr.io/springboot-app:2.0.0"|' \
  environments/prod/terraform.prod.tfvars

./deploy.sh prod plan
# REVIEW PLAN CAREFULLY
./deploy.sh prod apply
./deploy.sh prod logs
```

### Rollback to Previous Version

```bash
# If prod deployment fails, rollback:
sed -i 's|container_image.*|container_image          = "myacr.azurecr.io/springboot-app:1.0.0"|' \
  environments/prod/terraform.prod.tfvars

./deploy.sh prod plan
./deploy.sh prod apply
```

---

## Monitoring and Maintenance

### Daily Monitoring Tasks

```bash
# Check all environments are healthy
for env in dev uat prod; do
  echo "=== $env ==="
  ./deploy.sh $env logs | head -20
done

# Monitor key metrics
make output ENV=prod | head -5
```

### Weekly Maintenance

```bash
# Check PostgreSQL backup status
az postgres flexible-server backup list --name my-springboot-app-prod --resource-group my-springboot-prod-rg

# Verify network connectivity
./deploy.sh prod output | grep postgres_server_fqdn

# Test failover (in UAT only)
make scale-down ENV=uat
sleep 30
make scale-up ENV=uat
```

### Database Backups

```bash
# List backups
az postgres flexible-server backup list \
  --name my-springboot-app-prod \
  --resource-group my-springboot-prod-rg

# Create manual backup
az postgres flexible-server backup create \
  --name my-springboot-app-prod-backup-$(date +%Y%m%d) \
  --name my-springboot-app-prod \
  --resource-group my-springboot-prod-rg
```

### Scaling Adjustments

```bash
# Increase prod replicas if demand increases
sed -i 's/max_replicas.*/max_replicas             = 10/' \
  environments/prod/terraform.prod.tfvars

./deploy.sh prod apply

# Reduce dev replicas to save costs
sed -i 's/min_replicas.*/min_replicas             = 0/' \
  environments/dev/terraform.dev.tfvars

./deploy.sh dev apply
```

---

## Troubleshooting

### Application Won't Start

```bash
# View logs for errors
./deploy.sh dev logs

# Check specific error types
./deploy.sh dev logs | grep -i error
./deploy.sh dev logs | grep -i exception

# Common causes:
# - Container image not found in ACR
# - Environment variables not set
# - Database connection failed
# - Java heap space issues (increase container_memory)
```

### Database Connection Issues

```bash
# Check database is running
terraform output -var-file="environments/dev/terraform.dev.tfvars" \
  postgres_server_fqdn

# Verify connection string in Container App
./deploy.sh dev output | grep DATASOURCE

# Test database connectivity
psql -h <postgres-fqdn> -U devadmin -d appdb_dev
```

### Networking Issues

```bash
# Check Virtual Network configuration
az network vnet list --resource-group my-springboot-dev-rg

# Check subnets
az network vnet subnet list \
  --vnet-name my-springboot-app-dev-vnet \
  --resource-group my-springboot-dev-rg
```

### State Issues

```bash
# If Terraform state is locked
./deploy.sh dev state

# Force unlock (use with caution)
terraform force-unlock <LOCK_ID>

# Refresh state
./deploy.sh dev refresh
```

### Cost Issues

```bash
# Check what resources are running
./deploy.sh prod output

# Review container size
make output ENV=prod | grep -i "cpu\|memory"

# Review database SKU
make output ENV=prod | grep sku

# To reduce, update terraform.prod.tfvars and redeploy
```

---

## Advanced: Cost Optimization

### Development Environment (Minimal Cost)
```bash
# Already configured for minimum cost
# - 0.25 CPU, 512MB memory
# - 1 replica (no HA)
# - B1ms database
# ~$20/month
```

### UAT Environment (Balanced Cost)
```bash
# Good balance of testing capability and cost
# - 0.5 CPU, 1GB memory
# - 2 replicas for load testing
# - B2s database
# ~$50/month
```

### Production Environment (Full Features)
```bash
# Production-grade with high availability
# - 1 CPU, 2GB memory
# - 2-5 replicas with auto-scaling
# - D2s_v3 database with backups
# ~$100-150/month
```

---

## Advanced: Remote State Management

For team collaboration, use Azure Storage for Terraform state:

```bash
# Create state storage
az group create -n terraform-state-rg -l eastus

for env in dev uat prod; do
  az storage account create \
    --name terraformstate$env \
    --resource-group terraform-state-rg \
    --location eastus \
    --sku Standard_LRS
  
  az storage container create \
    --account-name terraformstate$env \
    --name tfstate
done

# Update backend.tf for each environment to use storage

# Then initialize Terraform for each environment
./deploy.sh dev init
./deploy.sh uat init
./deploy.sh prod init
```

---

For more information, see:
- [README.md](README.md) - Comprehensive documentation
- [QUICKSTART.md](QUICKSTART.md) - Quick reference
- [environments/README.md](environments/README.md) - Environment-specific details
- [KEYVAULT.md](KEYVAULT.md) - Secrets management
