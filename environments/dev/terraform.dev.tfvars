# Development Environment Configuration

resource_group_name = "my-springboot-dev-rg"
location             = "eastus"
app_name             = "my-springboot-app-dev"
spring_profile       = "dev"

# Container configuration - smaller for dev
container_image  = "myacr.azurecr.io/springboot-app:latest"
container_cpu    = "0.25"
container_memory = "512Mi"
app_port         = 8080

# Scaling - minimal for dev
min_replicas = 1
max_replicas = 1

# PostgreSQL configuration - smaller for dev
postgres_admin_username = "devadmin"
postgres_admin_password = "DevPassword123!@#"
postgres_sku            = "B_Standard_B1ms"
postgres_storage_mb     = 16384  # 16GB
postgres_version        = "14"

# Database
database_name = "appdb_dev"

# Spring Boot configuration
hibernate_ddl_auto = "create-drop"  # Recreate schema on restart for dev
