# Deploy Spring Boot on Azure with Terraform

Quick reference guide for your infrastructure template.

## 📁 File Structure

```
.
├── main.tf                    # Core infrastructure resources
├── variables.tf               # Input variable definitions
├── outputs.tf                 # Output values and references
├── provider.tf                # Terraform provider configuration
├── locals.tf                  # Local values and tagging
├── terraform.tfvars.example   # Example variables file
├── README.md                  # Detailed documentation
├── Makefile                   # Common commands
├── .gitignore                 # Git ignore patterns
└── QUICKSTART.md             # This file
```

## 🚀 Quick Start (5 minutes)

### 1. Prerequisites
- Azure CLI installed and authenticated: `az login`
- Terraform installed
- Docker image of Spring Boot app pushed to ACR

### 2. Configure Variables
```bash
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

Key variables to set:
- `container_image`: Your ACR image URL
- `postgres_admin_password`: Strong password
- `app_name`: Your application name

### 3. Deploy
```bash
terraform init
terraform plan
terraform apply
```

### 4. Access Your Application
```bash
terraform output container_app_url
```

Open the URL in your browser.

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

## 🔧 Common Tasks

### View Logs
```bash
make logs
# or
az containerapp logs show -n springboot-app -g my-springboot-rg --tail 100
```

### Scale Application
Edit `variables.tf` and modify `min_replicas` or `max_replicas`, then:
```bash
terraform apply
```

### Update Application
Push new Docker image to ACR, update `container_image` in `terraform.tfvars`:
```bash
terraform apply
```

### Check Database
```bash
terraform output postgres_server_fqdn
# Connect via psql or Azure Portal Data Studio
```

### Destroy Everything
```bash
terraform destroy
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

## 🐛 Troubleshooting

### Container App won't start
```bash
az containerapp logs show -n springboot-app -g my-springboot-rg
# Check for Java errors, missing environment variables
```

### Can't connect to database
- Verify connection string in Container App env vars
- Check PostgreSQL firewall rules: `az postgres flexible-server firewall-rule list`
- Ensure both in same VNet

### Terraform state locked
```bash
terraform force-unlock <LOCK_ID>
```

### Out of disk space on PostgreSQL
Increase `postgres_storage_mb` in variables and re-apply.

## 📚 Additional Resources

- [Terraform Azure Provider Docs](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Container Apps Documentation](https://learn.microsoft.com/en-us/azure/container-apps/)
- [PostgreSQL Flexible Server Guide](https://learn.microsoft.com/en-us/azure/postgresql/flexible-server/)
- [Azure CLI Reference](https://learn.microsoft.com/en-us/cli/azure/)

## 📝 Next Steps

1. Update `terraform.tfvars` with your specific values
2. Run `terraform init` to initialize Terraform
3. Run `terraform plan` to preview changes
4. Run `terraform apply` to deploy
5. Test your application at the provided URL
6. Monitor via Application Insights and Logs

---

For detailed documentation, see [README.md](README.md)
