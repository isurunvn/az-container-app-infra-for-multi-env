# Deploy Spring Boot on Azure with Terraform

Quick reference guide for your infrastructure template.

## 📁 File Structure

```
.
├── main.tf                          # Core infrastructure resources
├── variables.tf                     # Input variable definitions
├── outputs.tf                       # Output values and references
├── provider.tf                      # Terraform provider configuration
├── locals.tf                        # Local values and tagging
├── terraform.tfvars.example         # Example variables file
├── deploy.sh                        # Deployment automation script
├── build-and-push.sh                # Docker build and push script
├── Makefile                         # Common commands
├── README.md                        # Detailed documentation
├── QUICKSTART.md                    # This file
├── KEYVAULT.md                      # Key Vault integration guide
├── .gitignore                       # Git ignore patterns
└── environments/
    ├── dev/                         # Development environment
    │   ├── terraform.dev.tfvars     # Dev configuration
    │   └── backend.tf               # Dev state backend
    ├── uat/                         # UAT environment
    │   ├── terraform.uat.tfvars     # UAT configuration
    │   └── backend.tf               # UAT state backend
    └── prod/                        # Production environment
        ├── terraform.prod.tfvars    # Prod configuration
        └── backend.tf               # Prod state backend
```

## 🚀 Quick Start (5 minutes)

### 1. Prerequisites
- Azure CLI installed and authenticated: `az login`
- Terraform installed
- Docker image of Spring Boot app pushed to ACR

### 2. Deploy to Development

```bash
# Option A: Using deploy script
chmod +x deploy.sh
./deploy.sh dev init
./deploy.sh dev plan
./deploy.sh dev apply
```

Or using Makefile:
```bash
# Option B: Using Makefile
make env-init ENV=dev
make env-plan ENV=dev
make env-apply ENV=dev
```

### 3. Access Your Application
```bash
make output ENV=dev
# Look for container_app_url in outputs
```

### 4. Deploy to Other Environments
```bash
# UAT
make env-apply ENV=uat

# Production (after thorough testing)
make env-apply ENV=prod
```

## 📊 Infrastructure Components

| Component | Purpose | Notes |
|-----------|---------|-------|
| Resource Group | Container for all resources | Auto-created |
| Virtual Network | Private network | 10.0.0.0/16 |
| Container App | Runs Spring Boot app | Auto-scaling enabled |
| PostgreSQL Flexible | Managed database | Private endpoint |
| App Insights | Application monitoring | Automatic |
| Log Analytics | Log aggregation | Automatic |
| Storage Account | File storage | Optional usage |
| Managed Identity | Secure auth | For Azure services |

## 🔧 Common Environment Tasks

### View Application Logs
```bash
make logs ENV=dev       # View dev logs
make logs ENV=uat       # View UAT logs
make logs ENV=prod      # View prod logs

# Stream live logs
make tail ENV=prod
```

### View Terraform Outputs
```bash
make output ENV=dev     # List all dev outputs
make output ENV=prod    # List all prod outputs

# Get specific outputs
terraform output -var-file="environments/dev/terraform.dev.tfvars" container_app_url
```

### Update Application in Specific Environment
```bash
# Build and push new version
./build-and-push.sh myacr springboot-app 2.0.0

# Update and deploy to dev
# Edit environments/dev/terraform.dev.tfvars
# Change container_image version
make env-plan ENV=dev
make env-apply ENV=dev

# After testing in dev, deploy to prod
make env-plan ENV=prod
make env-apply ENV=prod
```

## 🔐 Security Best Practices

1. **Never commit `terraform.tfvars`** - it contains passwords
2. **Use Azure Key Vault** for sensitive data in production
3. **Enable managed backup** for PostgreSQL
4. **Restrict VNet access** - database is private by default
5. **Use strong passwords** - minimum 12 characters, mixed case, numbers, symbols

## 📈 Monitoring

- **Application Insights**: Azure Portal → Application Insights resource
- **Container Logs**: `make logs` or Azure Portal → Container Apps → Logs
- **Database Performance**: Azure Portal → PostgreSQL Server → Metrics
- **VNet Connectivity**: Check Network Watcher for diagnostics

## 💰 Estimated Costs (Monthly)

- Container Apps (1 replica, 0.5 CPU, 1GB RAM): ~$20-30
- PostgreSQL Flexible Server (B1ms, 32GB): ~$40-50
- Storage Account: ~$5-10
- Log Analytics: ~$5-10
- Application Insights: ~$5

**Total: ~$75-100/month** (development tier)

Costs vary by region and usage patterns.

## 🐛 Troubleshooting Environment-Specific Issues

### Container App won't start
```bash
make logs ENV=dev       # View dev environment logs
# Check for Java errors, missing environment variables
```

### Can't connect to database in an environment
```bash
# Check environment configuration
cat environments/dev/terraform.dev.tfvars | grep postgres

# Verify connection string in Container App env vars
make output ENV=dev | grep postgres_server_fqdn
```

### Terraform state issues
```bash
# Check state for specific environment
make state ENV=dev

# Refresh state for environment
make refresh ENV=dev

# Unlock state if locked
terraform force-unlock <LOCK_ID>
```

### Environment-specific scaling issues
```bash
# For dev: ensure min_replicas=1, max_replicas=1
make scale-down ENV=dev

# For prod: ensure proper scaling
make scale-up ENV=prod
```

## 📚 Additional Resources

- [Terraform Azure Provider Docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Container Apps Documentation](https://learn.microsoft.com/en-us/azure/container-apps/)
- [PostgreSQL Flexible Server Guide](https://learn.microsoft.com/en-us/azure/postgresql/flexible-server/)
- [Azure CLI Reference](https://learn.microsoft.com/en-us/cli/azure/)

## 📝 Quick Start by Environment

### Development Environment
1. `./deploy.sh dev init` - Initialize dev environment
2. `./deploy.sh dev plan` - Review changes
3. `./deploy.sh dev apply` - Deploy to dev
4. Test your application
5. View logs: `./deploy.sh dev logs`

### UAT Environment
1. `./deploy.sh uat init` - Initialize UAT environment
2. `./deploy.sh uat plan` - Review changes
3. `./deploy.sh uat apply` - Deploy to UAT
4. Run UAT tests
5. Monitor: `make tail ENV=uat`

### Production Environment
1. Only after successful UAT testing
2. `./deploy.sh prod init` - Initialize prod
3. `./deploy.sh prod plan` - Review changes carefully
4. `./deploy.sh prod apply` - Deploy to production
5. Monitor: `make logs ENV=prod`

### Destroy Specific Environment
```bash
./deploy.sh dev destroy     # Remove dev
./deploy.sh uat destroy     # Remove UAT
./deploy.sh prod destroy    # Remove prod (careful!)
```

---

For detailed documentation, see [README.md](README.md)
