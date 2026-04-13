# Multi-Environment Configuration

This directory contains environment-specific configurations for dev, uat, and prod deployments.

## Structure

Each environment has its own configuration files:

```
environments/
├── dev/
│   ├── terraform.dev.tfvars    # Dev-specific variables
│   └── backend.tf              # Dev state backend configuration
├── uat/
│   ├── terraform.uat.tfvars    # UAT-specific variables
│   └── backend.tf              # UAT state backend configuration
└── prod/
    ├── terraform.prod.tfvars   # Prod-specific variables
    └── backend.tf              # Prod state backend configuration
```

## Environment Characteristics

### Development
- **Purpose**: Development and testing
- **Container**: 0.25 CPU, 512MB memory, 1 replica
- **Database**: B1ms SKU, 16GB storage, auto-grow enabled
- **Hibernate**: `create-drop` (schema recreated on restart)
- **Cost**: ~$20/month
- **Data Persistence**: Not guaranteed (good for dev/testing)

### UAT
- **Purpose**: User acceptance testing
- **Container**: 0.5 CPU, 1GB memory, 1-2 replicas
- **Database**: B2s SKU, 32GB storage, auto-grow enabled
- **Hibernate**: `validate` (schema validation only)
- **Cost**: ~$50/month
- **Data Persistence**: Important (test data)

### Production
- **Purpose**: Live application
- **Container**: 1 CPU, 2GB memory, 2-5 replicas (auto-scaling)
- **Database**: D2s_v3 SKU, 64GB storage, auto-grow enabled
- **Hibernate**: `validate` (schema validation only)
- **Cost**: ~$100-150/month
- **Data Persistence**: Critical (backup enabled)
- **High Availability**: Multiple replicas, read replicas available

## Deployment Workflow

### 1. Initial Setup

```bash
# Configure dev environment
nano environments/dev/terraform.dev.tfvars
# Set: container_image, postgres_admin_username, postgres_admin_password, etc.

# Initialize dev
./deploy.sh dev init
./deploy.sh dev plan
./deploy.sh dev apply
```

### 2. Deploy to UAT (After successful dev testing)

```bash
# Configure UAT environment
nano environments/uat/terraform.uat.tfvars
# Update with your UAT-specific values

# Initialize and deploy UAT
./deploy.sh uat init
./deploy.sh uat plan
./deploy.sh uat apply

# Perform UAT testing
./deploy.sh uat logs
./deploy.sh uat tail  # Stream logs
```

### 3. Deploy to Production (After UAT sign-off)

```bash
# Configure production environment
nano environments/prod/terraform.prod.tfvars
# Update with your prod-specific values

# Initialize and deploy production
./deploy.sh prod init
./deploy.sh prod plan
./deploy.sh prod apply

# Monitor prod
./deploy.sh prod logs
make tail ENV=prod
```

## Configuration Variables

### Key Variables to Update for Each Environment

| Variable | Dev | UAT | Prod |
|----------|-----|-----|------|
| resource_group_name | `*-dev-rg` | `*-uat-rg` | `*-prod-rg` |
| app_name | `app-dev` | `app-uat` | `app-prod` |
| container_image | Latest/dev tag | vX.X.X tag | Stable tag |
| container_cpu | 0.25 | 0.5 | 1 |
| container_memory | 512Mi | 1Gi | 2Gi |
| min_replicas | 1 | 1 | 2 |
| max_replicas | 1 | 2 | 5 |
| postgres_sku | B_Standard_B1ms | B_Standard_B2s | D_Standard_D2s_v3 |
| postgres_storage_mb | 16384 | 32768 | 65536 |
| hibernate_ddl_auto | create-drop | validate | validate |

## State Management

Each environment maintains its own Terraform state:

- **Dev**: `dev.tfstate` (can use local or remote)
- **UAT**: `uat.tfstate` (recommend remote)
- **Prod**: `prod.tfstate` (must use remote)

### Enable Remote State Backend

Uncomment the `backend "azurerm"` block in each environment's `backend.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "terraformstate<env>"
    container_name       = "tfstate"
    key                  = "<env>.tfstate"
  }
}
```

Create the state storage accounts:

```bash
# Create resource group
az group create -n terraform-state-rg -l eastus

# Create storage accounts for each environment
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
```

## Secrets Management

### Option 1: Environment Variables
```bash
export TF_VAR_postgres_admin_password="YourSecurePassword"
export TF_VAR_postgres_admin_username="dbadmin"
./deploy.sh dev apply
```

### Option 2: Azure Key Vault (Recommended)
See `KEYVAULT.md` in the root directory for Key Vault integration.

### Option 3: Local Variables (Dev Only)
For local development, you can use `*.tfvars` files, but never commit them to version control.

## Application Updates

### Promote New Version Through Environments

```bash
# Build and push new version
./build-and-push.sh myacr springboot-app 2.0.0

# Update dev environment
sed -i 's/container_image.*/container_image = "myacr.azurecr.io\/springboot-app:2.0.0"/' \
  environments/dev/terraform.dev.tfvars

# Deploy to dev
./deploy.sh dev apply

# After testing in dev, update UAT
sed -i 's/container_image.*/container_image = "myacr.azurecr.io\/springboot-app:2.0.0"/' \
  environments/uat/terraform.uat.tfvars
./deploy.sh uat apply

# After UAT approval, update prod
sed -i 's/container_image.*/container_image = "myacr.azurecr.io\/springboot-app:2.0.0"/' \
  environments/prod/terraform.prod.tfvars
./deploy.sh prod apply
```

## Monitoring by Environment

```bash
# View dev logs
./deploy.sh dev logs

# Stream UAT logs
make tail ENV=uat

# Check prod application health
terraform output -var-file="environments/prod/terraform.prod.tfvars" container_app_url

# View prod outputs
make output ENV=prod
```

## Scaling by Environment

```bash
# Dev: Keep minimal (already scaled down)
make scale-down ENV=dev

# UAT: Scale up for testing load
make scale-up ENV=uat

# Prod: Verify correct scaling configuration
make output ENV=prod | grep replicas
```

## Disaster Recovery

### Backup Database in Each Environment

```bash
# Backup dev database
az postgres flexible-server backup create \
  --name my-springboot-app-dev \
  --resource-group my-springboot-dev-rg

# Backup prod database
az postgres flexible-server backup create \
  --name my-springboot-app-prod \
  --resource-group my-springboot-prod-rg
```

### Environment Isolation Safety

Each environment is completely isolated:
- Separate resource groups
- Separate networks (VNets)
- Separate databases
- Separate storage accounts
- No shared resources

This prevents accidental cross-environment contamination.

## Cost Optimization by Environment

### Dev Environment
- Use smaller compute (0.25 CPU)
- No redundancy needed
- Can delete and recreate
- ~$20/month

### UAT Environment
- Moderate compute (0.5 CPU)
- Some redundancy (2 replicas max)
- Should persist test data
- ~$50/month

### Prod Environment
- Larger compute (1 CPU)
- Full redundancy (2-5 replicas)
- Backup and recovery features
- ~$100-150/month

## Troubleshooting by Environment

### All Environments
```bash
# Initialize properly
./deploy.sh <ENV> init

# Validate configuration
terraform validate

# Check state
make state ENV=<ENV>
```

### Dev-Specific Issues
- Dev database auto-recreates (create-drop mode)
- Single replica means no HA
- Good for breaking things and learning

### UAT-Specific Issues
- Validate-only means schema won't auto-update
- Update schema manually or destroy/recreate
- Run load tests to prepare for prod

### Prod-Specific Issues
- Validate-only means schema won't auto-update
- Run migrations before deploying new code
- Multiple replicas for load balancing

## Environment Promotion Checklist

### Dev → UAT
- [ ] All dev tests passing
- [ ] Code reviewed
- [ ] Updated container image tagged
- [ ] UAT environment variables configured
- [ ] Database migration scripts prepared
- [ ] UAT plan reviewed
- [ ] Capacity planning done

### UAT → Prod
- [ ] All UAT tests passed
- [ ] UAT sign-off received
- [ ] Performance tested
- [ ] Security scanning passed
- [ ] Prod configuration reviewed
- [ ] Backup strategy verified
- [ ] Rollback plan documented
- [ ] Change management approved

---

For detailed information, see the environment-specific `.tfvars` files or root documentation.
