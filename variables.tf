variable "resource_group_name" {
  description = "Name of the Azure Resource Group"
  type        = string
  default     = "spring-boot-rg"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "app_name" {
  description = "Application name (used for resource naming)"
  type        = string
  default     = "springboot-app"
}

variable "container_image" {
  description = "Docker container image URL (e.g., myregistry.azurecr.io/springboot-app:latest)"
  type        = string
}

variable "container_cpu" {
  description = "CPU allocation for container in cores"
  type        = string
  default     = "0.5"
}

variable "container_memory" {
  description = "Memory allocation for container in GB"
  type        = string
  default     = "1Gi"
}

variable "app_port" {
  description = "Port the Spring Boot application listens on"
  type        = number
  default     = 8080
}

variable "min_replicas" {
  description = "Minimum number of replicas"
  type        = number
  default     = 1
}

variable "max_replicas" {
  description = "Maximum number of replicas"
  type        = number
  default     = 3
}

variable "postgres_admin_username" {
  description = "PostgreSQL administrator username"
  type        = string
  sensitive   = true
}

variable "postgres_admin_password" {
  description = "PostgreSQL administrator password"
  type        = string
  sensitive   = true
}

variable "postgres_sku" {
  description = "PostgreSQL SKU (e.g., B_Standard_B1ms, D_Standard_D2s_v3)"
  type        = string
  default     = "B_Standard_B1ms"
}

variable "postgres_storage_mb" {
  description = "PostgreSQL storage in MB"
  type        = number
  default     = 32768 # 32GB
}

variable "postgres_version" {
  description = "PostgreSQL version"
  type        = string
  default     = "14"
}

variable "database_name" {
  description = "Application database name"
  type        = string
  default     = "appdb"
}

variable "hibernate_ddl_auto" {
  description = "Hibernate DDL auto configuration (validate, update, create, create-drop)"
  type        = string
  default     = "validate"
}

variable "spring_profile" {
  description = "Spring active profile"
  type        = string
  default     = "production"
}
