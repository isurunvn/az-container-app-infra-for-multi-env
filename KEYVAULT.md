# Advanced: Using Azure Key Vault with Terraform

This guide shows how to use Azure Key Vault for managing sensitive data instead of storing passwords in terraform.tfvars.

## Prerequisites

- Azure CLI installed and authenticated
- Azure Key Vault created in your Azure subscription
- Appropriate RBAC permissions

## Step 1: Create Key Vault (if not exists)

```bash
az keyvault create \
  --name mykeyvault \
  --resource-group my-springboot-rg \
  --location eastus
```

## Step 2: Store Secrets in Key Vault

```bash
# Store PostgreSQL admin password
az keyvault secret set \
  --vault-name mykeyvault \
  --name "postgres-admin-password" \
  --value "YourSecurePassword123!@#"

# Store other sensitive values user needs
az keyvault secret set \
  --vault-name mykeyvault \
  --name "postgres-admin-username" \
  --value "dbadmin"
```

## Step 3: Create keyvault.tf

Add this to your Terraform configuration:

```hcl
# Data source to reference existing Key Vault
data "azurerm_key_vault" "kv" {
  name                = "mykeyvault"
  resource_group_name = azurerm_resource_group.rg.name
}

# Reference secrets from Key Vault
data "azurerm_key_vault_secret" "postgres_password" {
  name         = "postgres-admin-password"
  key_vault_id = data.azurerm_key_vault.kv.id
}

data "azurerm_key_vault_secret" "postgres_username" {
  name         = "postgres-admin-username"
  key_vault_id = data.azurerm_key_vault.kv.id
}
```

## Step 4: Update main.tf

In the `azurerm_postgresql_flexible_server` resource, use:

```hcl
resource "azurerm_postgresql_flexible_server" "postgres" {
  # ... other config ...
  administrator_login    = data.azurerm_key_vault_secret.postgres_username.value
  administrator_password = data.azurerm_key_vault_secret.postgres_password.value
}
```

## Step 5: Update variables.tf

Make PostgreSQL credentials optional since they come from Key Vault:

```hcl
variable "postgres_admin_username" {
  description = "PostgreSQL administrator username (optional if using Key Vault)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "postgres_admin_password" {
  description = "PostgreSQL administrator password (optional if using Key Vault)"
  type        = string
  default     = ""
  sensitive   = true
}
```

## Step 6: Update terraform.tfvars

```bash
# You can now leave these empty or omit them
postgres_admin_username = ""
postgres_admin_password = ""
```

## Step 7: Deploy

```bash
terraform init
terraform plan
terraform apply
```

## Benefits

✅ Secrets not stored in version control
✅ Centralized secret management
✅ Audit trail of access
✅ Rotation capabilities
✅ RBAC integration
✅ Encryption at rest

## Grant Container App Access to Key Vault

To allow your Container App to access Key Vault:

```hcl
# In main.tf, add role assignment
resource "azurerm_role_assignment" "container_app_kv_access" {
  scope              = data.azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id       = azurerm_user_assigned_identity.app_identity.principal_id
}
```

## Retrieving Secrets in Application

If your Spring Boot app needs to access Key Vault directly:

### 1. Add Azure Key Vault dependency to POM.xml

```xml
<dependency>
    <groupId>com.microsoft.azure</groupId>
    <artifactId>azure-keyvault-secrets-spring</artifactId>
    <version>4.0.0</version>
</dependency>
```

### 2. Configure in application.properties

```properties
spring.cloud.azure.keyvault.secret.endpoint=https://mykeyvault.vault.azure.net/
```

### 3. Inject secrets in your code

```java
@Value("${postgres-admin-password}")
private String dbPassword;
```

## Troubleshooting

### "Access Denied" error

Ensure your user/service principal has permissions:

```bash
az keyvault set-policy \
  --name mykeyvault \
  --object-id <your-object-id> \
  --secret-permissions get list
```

### Terraform can't find Key Vault

Verify:
```bash
az keyvault show --name mykeyvault --resource-group my-springboot-rg
```

## Best Practices

1. **Rotation**: Regularly rotate secrets
2. **Audit Logging**: Enable Key Vault logging
3. **RBAC**: Use least privilege principle
4. **Versioning**: Store multiple versions of secrets
5. **Alerts**: Set up alerts for suspicious access

---

For more information: https://learn.microsoft.com/en-us/azure/key-vault/general/basic-concepts
