# Production Environment Configuration

resource_group_name = "my-springboot-prod-rg"
location             = "eastus"
app_name             = "my-springboot-app-prod"
spring_profile       = "production"

# Container configuration - larger for production
container_image  = "myacr.azurecr.io/springboot-app:v1.0.0"
container_cpu    = "1"
container_memory = "2Gi"
app_port         = 8080

# Scaling - aggressive for production
min_replicas = 2
max_replicas = 5

# PostgreSQL configuration - larger for production
postgres_admin_username = "prodadmin"
postgres_admin_password = "ProdPassword123!@#SecureValue"
postgres_sku            = "D_Standard_D2s_v3"
postgres_storage_mb     = 65536  # 64GB
postgres_version        = "14"

# Database
database_name = "appdb_prod"

# Spring Boot configuration
hibernate_ddl_auto = "validate"  # Validate only for prod
