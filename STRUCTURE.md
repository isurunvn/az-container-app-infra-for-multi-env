# Infrastructure Template Structure

Complete directory structure and file organization for multi-environment Spring Boot deployment.

## Directory Layout

```
tf-template/
├── README.md                          # Main documentation (updated for multi-env)
├── QUICKSTART.md                      # Quick reference (updated for multi-env)
├── DEPLOYMENT_GUIDE.md                # Step-by-step deployment guide (NEW)
├── COMMANDS_REFERENCE.md              # All commands reference (NEW)
├── KEYVAULT.md                        # Secrets management guide
├── STRUCTURE.md                       # This file
│
├── Core Terraform Files
├── main.tf                            # Infrastructure resources definition
├── variables.tf                       # Variable definitions
├── outputs.tf                         # Output values
├── provider.tf                        # Provider configuration
├── locals.tf                          # Local values and tags
│
├── Configuration & Templates
├── terraform.tfvars.example           # Example configuration template
│
├── Automation Scripts
├── deploy.sh                          # Multi-environment deployment script (NEW)
├── build-and-push.sh                  # Docker build and ACR push helper
├── setup-environments.sh              # Environment validation script
├── Makefile                           # Make commands (updated for multi-env)
│
├── Git Configuration
├── .gitignore                         # Git ignore patterns (updated)
│
└── environments/                      # Environment-specific configurations (NEW)
    ├── README.md                      # Environment guide
    │
    ├── dev/                           # Development environment
    │   ├── terraform.dev.tfvars       # Dev configuration (0.25 CPU, 512MB RAM, 1 replica)
    │   └── backend.tf                 # Dev state backend
    │
    ├── uat/                           # UAT environment
    │   ├── terraform.uat.tfvars       # UAT configuration (0.5 CPU, 1GB RAM, 2 replicas)
    │   └── backend.tf                 # UAT state backend
    │
    └── prod/                          # Production environment
        ├── terraform.prod.tfvars      # Prod configuration (1 CPU, 2GB RAM, 2-5 replicas)
        └── backend.tf                 # Prod state backend
```

## File Descriptions

### Documentation Files

| File | Purpose | Audience |
|------|---------|----------|
| README.md | Comprehensive documentation with setup instructions | All users |
| QUICKSTART.md | Quick start guide for each environment | New users |
| DEPLOYMENT_GUIDE.md | Step-by-step deployment walkthrough | DevOps engineers |
| COMMANDS_REFERENCE.md | All available commands and examples | Developers |
| STRUCTURE.md | This file explaining file organization | All users |
| KEYVAULT.md | Azure Key Vault integration guide | Security-conscious users |

### Terraform Configuration Files (Root Directory)

| File | Purpose |
|------|---------|
| main.tf | Core infrastructure: VNet, Container App, PostgreSQL, etc. |
| variables.tf | Variable definitions with defaults |
| outputs.tf | Output values (URLs, database info, etc.) |
| provider.tf | Azure provider configuration |
| locals.tf | Local values and common tags |

### Automation Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| deploy.sh | Multi-environment deployment automation | `./deploy.sh <env> <command>` |
| build-and-push.sh | Docker build and ACR push | `./build-and-push.sh <acr> <image> <tag>` |
| setup-environments.sh | Validate environment setup | `./setup-environments.sh` |
| Makefile | Make-based commands for all operations | `make <target> ENV=<env>` |

### Environment Configurations

Each environment (`dev`, `uat`, `prod`) contains:

| File | Purpose |
|------|---------|
| terraform.<env>.tfvars | Environment-specific variables (CPU, memory, replicas, database, etc.) |
| backend.tf | State file backend configuration |

### Configuration & Templates

| File | Purpose |
|------|---------|
| terraform.tfvars.example | Template for root-level variables |
| .gitignore | Git ignore patterns (protects secrets) |

## Environment Specific Resources

Each environment creates isolated Azure resources:

### Development Environment

```
my-springboot-dev-rg (Resource Group)
├── my-springboot-app-dev (Container App)
│   ├── 0.25 CPU, 512MB memory
│   └── 1 replica (no scaling)
├── my-springboot-app-dev-postgres (PostgreSQL)
│   ├── B_Standard_B1ms SKU
│   ├── 16GB storage
│   └── create-drop DDL mode (recreates schema)
├── my-springboot-app-dev-vnet (Virtual Network)
│   ├── container-subnet (Container App)
│   └── postgres-subnet (PostgreSQL - private)
├── my-springboot-app-dev-law (Log Analytics)
├── my-springboot-app-dev-insights (Application Insights)
└── Additional networking resources
```

**Estimated Monthly Cost: ~$20-30**

### UAT Environment

```
my-springboot-uat-rg (Resource Group)
├── my-springboot-app-uat (Container App)
│   ├── 0.5 CPU, 1GB memory
│   └── 1-2 replicas (scaling for load testing)
├── my-springboot-app-uat-postgres (PostgreSQL)
│   ├── B_Standard_B2s SKU
│   ├── 32GB storage
│   └── validate DDL mode (schema validation)
├── my-springboot-app-uat-vnet (Virtual Network)
├── my-springboot-app-uat-law (Log Analytics)
├── my-springboot-app-uat-insights (Application Insights)
└── Additional networking resources
```

**Estimated Monthly Cost: ~$50-60**

### Production Environment

```
my-springboot-prod-rg (Resource Group)
├── my-springboot-app-prod (Container App)
│   ├── 1 CPU, 2GB memory
│   └── 2-5 replicas (auto-scaling for HA)
├── my-springboot-app-prod-postgres (PostgreSQL)
│   ├── D_Standard_D2s_v3 SKU (prod-grade)
│   ├── 64GB storage
│   ├── Auto-grow enabled
│   ├── 7-day backup retention
│   └── validate DDL mode (schema validation)
├── my-springboot-app-prod-vnet (Virtual Network)
├── my-springboot-app-prod-law (Log Analytics)
├── my-springboot-app-prod-insights (Application Insights)
└── Additional networking resources
```

**Estimated Monthly Cost: ~$100-150**

## Git Commit Strategy

Recommended files to commit to version control:

```bash
# DO commit these
✓ main.tf
✓ variables.tf
✓ outputs.tf
✓ provider.tf
✓ locals.tf
✓ Makefile
✓ *.md
✓ build-and-push.sh
✓ deploy.sh
✓ setup-environments.sh
✓ .gitignore
✓ environments/dev/terraform.dev.tfvars
✓ environments/uat/terraform.uat.tfvars
✓ environments/prod/terraform.prod.tfvars
✓ environments/prod/backend.tf
✓ environments/uat/backend.tf
✓ environments/dev/backend.tf
✓ environments/README.md

# DO NOT commit these
✗ .terraform/
✗ *.tfstate
✗ *.tfstate.backup
✗ terraform.tfvars (root level only)
✗ tfplan*
✗ .terraform.lock.hcl
✗ crash.log
✗ IDE files (.vscode, .idea)
```

## Quick Command Reference by Environment

### Development

```bash
make env-init ENV=dev
make env-plan ENV=dev
make env-apply ENV=dev
make logs ENV=dev
make tail ENV=dev
make output ENV=dev
```

### UAT

```bash
make env-init ENV=uat
make env-plan ENV=uat
make env-apply ENV=uat
make logs ENV=uat
make tail ENV=uat
make output ENV=uat
```

### Production

```bash
make env-init ENV=prod
make env-plan ENV=prod
make env-apply ENV=prod
make logs ENV=prod
make tail ENV=prod
make output ENV=prod
```

## Common Workflows

### Deploy All Environments from Scratch

```bash
./setup-environments.sh          # Validate setup
./build-and-push.sh myacr springboot-app 1.0.0  # Build image
make env-init ENV=dev            # Init dev
make env-apply ENV=dev           # Deploy dev
make env-init ENV=uat            # Init UAT
make env-apply ENV=uat           # Deploy UAT
make env-init ENV=prod           # Init prod
make env-apply ENV=prod          # Deploy prod
```

### Update Application Version

```bash
./build-and-push.sh myacr springboot-app 2.0.0  # New version
# Update container_image in each environment tfvars
make env-apply ENV=dev           # Update dev
make env-apply ENV=uat           # Update UAT
make env-apply ENV=prod          # Update prod
```

### Monitor All Environments

```bash
make tail ENV=dev &
make tail ENV=uat &
make tail ENV=prod &
wait
```

### Backup All Databases

```bash
for env in dev uat prod; do
  ./deploy.sh $env output | grep postgres
done
```

## Environment State Files

Terraform maintains separate state for each environment:

- **Dev State**: `environments/dev/` (or `.terraform/dev.tfstate` if local)
- **UAT State**: `environments/uat/` (or `.terraform/uat.tfstate` if local)
- **Prod State**: `environments/prod/` (or `.terraform/prod.tfstate` if local)

### State Backend Options

1. **Local (Default - Dev Only)**
   ```
   environments/dev/.terraform/terraform.tfstate
   environments/uat/.terraform/terraform.tfstate
   environments/prod/.terraform/terraform.tfstate
   ```

2. **Remote (Recommended - All Envs)**
   ```
   Azure Storage: terraformstatedev/tfstate/dev.tfstate
   Azure Storage: terraformstateuat/tfstate/uat.tfstate
   Azure Storage: terraformstateprod/tfstate/prod.tfstate
   ```

## Pre-Deployment Checklist

- [ ] All scripts are executable: `chmod +x *.sh`
- [ ] Azure CLI is installed: `az --version`
- [ ] Terraform is installed: `terraform version`
- [ ] Docker is installed: `docker --version`
- [ ] Authenticated to Azure: `az login`
- [ ] Docker image is in ACR
- [ ] Environment .tfvars files are configured
- [ ] Backend configuration is ready
- [ ] No PII in .tfvars files

## Support & Documentation

| Task | Reference |
|------|-----------|
| Initial setup | QUICKSTART.md |
| Step-by-step deployment | DEPLOYMENT_GUIDE.md |
| All available commands | COMMANDS_REFERENCE.md |
| Secrets management | KEYVAULT.md |
| Detailed documentation | README.md |
| Multi-environment info | environments/README.md |

---

**Last Updated**: April 2026
**Template Version**: 2.0 (Multi-Environment)
**Terraform Version**: >= 1.0
**Azure Provider**: >= 3.0
