# UAT Environment Configuration

resource_group_name = "my-springboot-uat-rg"
location             = "eastus"
app_name             = "my-springboot-app-uat"
spring_profile       = "uat"

# Container configuration - medium for UAT
container_image  = "myacr.azurecr.io/springboot-app:v1.0.0"
container_cpu    = "0.5"
container_memory = "1Gi"
app_port         = 8080

# Scaling - moderate for UAT
min_replicas = 1
max_replicas = 2

# PostgreSQL configuration - medium for UAT
postgres_admin_username = "uatadmin"
postgres_admin_password = "UATPassword123!@#"
postgres_sku            = "B_Standard_B2s"
postgres_storage_mb     = 32768  # 32GB
postgres_version        = "14"

# Database
database_name = "appdb_uat"

# Spring Boot configuration
hibernate_ddl_auto = "validate"  # Validate only for UAT
