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

### 2. Configure Terraform Variables

Copy the example variables file and customize for your environment:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` with your specific values:
- `container_image`: Your ACR image URI
- `postgres_admin_username`: PostgreSQL admin username
- `postgres_admin_password`: Strong password (store securely)
- Other resources names and configurations

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Review Plan

```bash
terraform plan -out=tfplan
```

Review the plan to ensure all resources will be created as expected.

### 5. Apply Configuration

```bash
terraform apply tfplan
```

### 6. Retrieve Outputs

After deployment, access your application and database information:

```bash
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

To deploy a new version of your application:

1. Build and push new Docker image to ACR
2. Update `container_image` variable in `terraform.tfvars`
3. Run:

```bash
terraform apply
```

Container App will pull the new image and restart.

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
