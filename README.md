# Spring Boot Application on Azure Terraform Template

This Terraform template provisions a complete infrastructure for deploying a Spring Boot application on Azure using Container Apps and PostgreSQL Flexible Server.

## Architecture Overview

- **Azure Container Apps**: Hosts the Spring Boot application with auto-scaling capabilities
- **Azure PostgreSQL Flexible Server**: Managed PostgreSQL database with network isolation
- **Virtual Network**: Private network for secure communication between services
- **Application Insights**: Monitoring and observability
- **Log Analytics**: Centralized logging
- **Azure Storage Account**: For application data storage
- **Managed Identity**: Secure authentication for the container app

## Prerequisites

1. **Azure Account**: Active Azure subscription
2. **Terraform**: Version 1.0 or higher
3. **Azure CLI**: Installed and logged in (`az login`)
4. **Docker Image**: Your Spring Boot application must be containerized and pushed to Azure Container Registry (ACR)

## Multi-Environment Setup

This template supports multiple environments: **dev**, **uat**, and **prod**. Each environment has its own configuration with different resource sizes, scaling policies, and database settings.

### Environment Structure

```
environments/
├── dev/
│   ├── terraform.dev.tfvars      # Dev-specific variables
│   └── backend.tf                 # Dev state backend config
├── uat/
│   ├── terraform.uat.tfvars      # UAT-specific variables
│   └── backend.tf                 # UAT state backend config
└── prod/
    ├── terraform.prod.tfvars     # Prod-specific variables
    └── backend.tf                 # Prod state backend config
```

### Environment Specifications

| Component | Dev | UAT | Prod |
|-----------|-----|-----|------|
| Container CPU | 0.25 | 0.5 | 1.0 |
| Container Memory | 512Mi | 1Gi | 2Gi |
| Min Replicas | 1 | 1 | 2 |
| Max Replicas | 1 | 2 | 5 |
| Database SKU | B1ms | B2s | D2s v3 |
| Storage | 16GB | 32GB | 64GB |
| Hibernate DDL | create-drop | validate | validate |

### Deploying to Multiple Environments

#### Quick Start Guide

1. **Initialize all environments**
   ```bash
   make env-init ENV=dev
   make env-init ENV=uat
   make env-init ENV=prod
   ```

2. **Deploy to each environment**
   ```bash
   ./deploy.sh dev apply
   ./deploy.sh uat apply
   ./deploy.sh prod apply
   ```

#### Managing Environments with Makefile

Deploy to a specific environment:
```bash
# Initialize
make env-init ENV=dev|uat|prod

# Plan changes
make env-plan ENV=dev|uat|prod

# Apply changes
make env-apply ENV=dev|uat|prod

# Destroy resources
make env-destroy ENV=dev|uat|prod

# View logs
make logs ENV=dev|uat|prod

# Stream logs
make tail ENV=dev|uat|prod

# Get outputs
make output ENV=dev|uat|prod

# Scale app
make scale-up ENV=dev|uat|prod
make scale-down ENV=dev|uat|prod
```

#### Backend Configuration

Each environment maintains separate Terraform state. Configure remote state in each `environments/[env]/backend.tf`:

```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "terraformstatedev"  # unique per environment
    container_name       = "tfstate"
    key                  = "dev.tfstate"
  }
}
```

#### Environment-Specific Considerations

**Development**
- Use for testing and experimentation
- Auto-scaling disabled (1 replica)
- Minimal resources to save costs
- Hibernate DDL: `create-drop` (schema recreated on restart)

**UAT**
- Staging environment for quality assurance
- Limited auto-scaling (1-2 replicas)
- Medium resources
- Hibernate DDL: `validate`

**Production**
- Live environment
- Aggressive auto-scaling (2-5 replicas)
- Larger resources for performance
- High availability recommended
- Hibernate DDL: `validate`

## Setup Instructions

### 1. Prepare Your Spring Boot Application

Build and push your Docker image to Azure Container Registry:

```bash
# Build Docker image
docker build -t springboot-app:1.0.0 .

# Tag for ACR
docker tag springboot-app:1.0.0 myacr.azurecr.io/springboot-app:1.0.0

# Login to ACR
az acr login --name myacr

# Push to ACR
docker push myacr.azurecr.io/springboot-app:1.0.0
```

Or use the provided helper script:
```bash
chmod +x build-and-push.sh
./build-and-push.sh myacr springboot-app 1.0.0
```

### 2. Configure Multi-Environment Variables

Each environment (dev, uat, prod) has its own configuration files in the `environments/` directory:

```bash
# Update dev environment
nano environments/dev/terraform.dev.tfvars

# Update UAT environment
nano environments/uat/terraform.uat.tfvars

# Update prod environment
nano environments/prod/terraform.prod.tfvars
```

Key values to update in each file:
- `container_image`: Your ACR image URI
- `postgres_admin_username`: PostgreSQL admin username
- `postgres_admin_password`: Strong password (store securely)
- `resource_group_name`: Azure resource group name for this environment

### 3. Deploy to an Environment

Use the provided deploy script or Makefile:

**Option A: Using deploy script (recommended)**
```bash
chmod +x deploy.sh
./deploy.sh dev init       # Initialize dev environment
./deploy.sh dev plan       # Preview changes for dev
./deploy.sh dev apply      # Deploy to dev
```

**Option B: Using Makefile**
```bash
make env-init ENV=dev      # Initialize dev environment
make env-plan ENV=dev      # Preview changes for dev
make env-apply ENV=dev     # Deploy to dev
```

### 4. Retrieve Outputs

After deployment, access your application and database information:

```bash
make output ENV=dev
terraform output container_app_url
terraform output postgres_server_fqdn
```

## Environment Variables Configuration

The Spring Boot application receives database connection details through environment variables set in the Container App:

```
SPRING_DATASOURCE_URL=jdbc:postgresql://<postgres-fqdn>:5432/<database-name>
SPRING_DATASOURCE_USERNAME=<postgres-admin-username>
SPRING_DATASOURCE_PASSWORD=<postgres-admin-password>
SPRING_JPA_HIBERNATE_DDL_AUTO=validate
SPRING_PROFILES_ACTIVE=production
```

Modify the `env` block in `main.tf` (azurerm_container_app resource) to add additional environment variables if needed.

## Database Connection from Spring Boot

Update your Spring Boot `application.properties` or `application.yml`:

```properties
spring.datasource.url=jdbc:postgresql://${SPRING_DATASOURCE_URL}
spring.datasource.username=${SPRING_DATASOURCE_USERNAME}
spring.datasource.password=${SPRING_DATASOURCE_PASSWORD}
spring.jpa.database-platform=org.hibernate.dialect.PostgreSQL10Dialect
spring.jpa.hibernate.ddl-auto=${SPRING_JPA_HIBERNATE_DDL_AUTO}
```

## Scaling Configuration

Adjust scaling in `variables.tf`:

```hcl
variable "min_replicas" {
  default = 1  # Minimum running instances
}

variable "max_replicas" {
  default = 3  # Maximum running instances
}
```

Container Apps will automatically scale between these limits based on demand.

## Monitoring

### Application Insights

The template creates Application Insights for monitoring:

```bash
terraform output application_insights_instrumentation_key
```

Add the instrumentation key to your Spring Boot application dependencies and configuration.

### Log Analytics

Logs from Container Apps are sent to Log Analytics Workspace. Query logs in Azure Portal:

```kusto
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == "my-springboot-app"
| order by TimeGenerated desc
```

## Security Considerations

1. **Sensitive Data**: Store `postgres_admin_password` in Azure Key Vault or environment variables, never in version control
2. **Network Isolation**: PostgreSQL is in a private subnet, only accessible from Container App via VNet
3. **Managed Identity**: Container App uses userAssignedIdentity for secure Azure service authentication
4. **SSL/TLS**: Container App ingress enforces HTTPS (`allow_insecure_connections = false`)

## Updating the Application

### Deploy New Version Across Environments

To deploy a new version of your application:

1. Build and push new Docker image to ACR
   ```bash
   docker build -t myacr.azurecr.io/springboot-app:v1.1.0 .
   docker push myacr.azurecr.io/springboot-app:v1.1.0
   ```

2. Update `container_image` in each environment tfvars file
   ```bash
   # Update dev
   sed -i 's|container_image.*|container_image  = "myacr.azurecr.io/springboot-app:v1.1.0"|' environments/dev/terraform.dev.tfvars

   # Repeat for uat and prod
   ```

3. Deploy to each environment
   ```bash
   make env-plan ENV=dev && make env-apply ENV=dev
   make env-plan ENV=uat && make env-apply ENV=uat
   make env-plan ENV=prod && make env-apply ENV=prod
   ```

Each environment will automatically pull the new image and restart without downtime due to Container Apps' rolling deployments.

### Infrastructure Changes Across Environments

When making infrastructure changes (e.g., database SKU, memory allocation):

1. Update the respective environment tfvars file
2. Plan the changes for review
3. Apply to nonprod environments first (dev, uat)
4. After validation, apply to production

```bash
# Test infrastructure change in dev
make env-plan ENV=dev
# Review the plan
make env-apply ENV=dev

# Once validated, promote to uat and prod
make env-plan ENV=uat && make env-apply ENV=uat
make env-plan ENV=prod && make env-apply ENV=prod
```

## Cost Optimization

To reduce costs:

- Reduce `container_cpu` and `container_memory` if possible
- Change `postgres_sku` to smaller tier (B_Standard_B1ms is minimum)
- Set `min_replicas = 1` and `max_replicas = 1` for no auto-scaling
- Enable geo_redundant_backup = false (already disabled)

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

Confirm the destruction when prompted.

## Troubleshooting

### Application not starting
- Check Container App logs: `az containerapp logs show -n <app-name> -g <resource-group>`
- Verify container image is accessible from ACR
- Check environment variables are correctly set

### Database connection issues
- Verify connection string in Container App environment variables
- Check PostgreSQL firewall rules
- Ensure both resources are in same VNet subnet

### Scaling not working
- Check Container App metrics in Azure Portal
- Verify min/max replicas are correctly configured
- Review CPU/memory thresholds

## Additional Resources

- [Azure Container Apps Documentation](https://learn.microsoft.com/en-us/azure/container-apps/)
- [Azure PostgreSQL Flexible Server](https://learn.microsoft.com/en-us/azure/postgresql/flexible-server/)
- [Terraform Azure Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Spring Boot on Azure](https://learn.microsoft.com/en-us/java/spring-framework/)
# az-container-app-infra-for-multi-env
