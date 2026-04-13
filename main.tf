# Resource Group
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location
}

# Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "${var.app_name}-vnet"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

# Subnet for Container App Environment
resource "azurerm_subnet" "container_subnet" {
  name                 = "${var.app_name}-container-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/23"]
}

# Subnet for PostgreSQL
resource "azurerm_subnet" "postgres_subnet" {
  name                 = "${var.app_name}-postgres-subnet"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.3.0/24"]

  service_endpoints = ["Microsoft.Storage"]

  delegation {
    name = "fs"
    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"
      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action",
      ]
    }
  }
}

# Private DNS Zone for PostgreSQL
resource "azurerm_private_dns_zone" "postgres_zone" {
  name                = "postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.rg.name
}

# Associate DNS Zone with Virtual Network
resource "azurerm_private_dns_zone_virtual_network_link" "postgres_vnet_link" {
  name                  = "${var.app_name}-postgres-link"
  private_dns_zone_name = azurerm_private_dns_zone.postgres_zone.name
  virtual_network_id    = azurerm_virtual_network.vnet.id
  resource_group_name   = azurerm_resource_group.rg.name
}

# Log Analytics Workspace for Container App monitoring
resource "azurerm_log_analytics_workspace" "law" {
  name                = "${var.app_name}-law"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

# Container App Environment
resource "azurerm_container_app_environment" "env" {
  name                           = "${var.app_name}-env"
  location                       = azurerm_resource_group.rg.location
  resource_group_name            = azurerm_resource_group.rg.name
  log_analytics_workspace_id     = azurerm_log_analytics_workspace.law.id
  infrastructure_subnet_id       = azurerm_subnet.container_subnet.id
  internal_load_balancer_enabled = false
}

# Storage Account for application data
resource "azurerm_storage_account" "storage" {
  name                     = replace("${var.app_name}storage", "-", "")
  resource_group_name      = azurerm_resource_group.rg.name
  location                 = azurerm_resource_group.rg.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  network_rules {
    default_action             = "Allow"
    virtual_network_subnet_ids = [azurerm_subnet.container_subnet.id]
  }
}

# PostgreSQL Flexible Server
resource "azurerm_postgresql_flexible_server" "postgres" {
  name                   = "${var.app_name}-postgres"
  location               = azurerm_resource_group.rg.location
  resource_group_name    = azurerm_resource_group.rg.name
  administrator_login    = var.postgres_admin_username
  administrator_password = var.postgres_admin_password

  sku_name   = var.postgres_sku
  storage_mb = var.postgres_storage_mb
  version    = var.postgres_version

  backup_retention_days        = 7
  geo_redundant_backup_enabled = false

  delegated_subnet_id             = azurerm_subnet.postgres_subnet.id
  private_dns_zone_id             = azurerm_private_dns_zone.postgres_zone.id
  high_availability_enabled       = false
  zone                            = "1"
  auto_grow_enabled               = true

  depends_on = [azurerm_private_dns_zone_virtual_network_link.postgres_vnet_link]
}

# PostgreSQL Database
resource "azurerm_postgresql_flexible_server_database" "app_db" {
  name            = var.database_name
  server_id       = azurerm_postgresql_flexible_server.postgres.id
  charset         = "UTF8"
  collation       = "en_US.utf8"
}

# PostgreSQL Firewall Rule (if needed for development)
resource "azurerm_postgresql_flexible_server_firewall_rule" "allow_azure" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.postgres.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# User-assigned managed identity for Container App
resource "azurerm_user_assigned_identity" "app_identity" {
  name                = "${var.app_name}-identity"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

# Container App for Spring Boot Application
resource "azurerm_container_app" "app" {
  name                         = var.app_name
  container_app_environment_id = azurerm_container_app_environment.env.id
  resource_group_name          = azurerm_resource_group.rg.name
  revision_mode                = "Single"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.app_identity.id]
  }

  template {
    container {
      name   = "springboot"
      image  = var.container_image
      cpu    = var.container_cpu
      memory = var.container_memory

      env {
        name  = "SPRING_DATASOURCE_URL"
        value = "jdbc:postgresql://${azurerm_postgresql_flexible_server.postgres.fqdn}:5432/${var.database_name}"
      }

      env {
        name  = "SPRING_DATASOURCE_USERNAME"
        value = var.postgres_admin_username
      }

      env {
        name  = "SPRING_DATASOURCE_PASSWORD"
        value = var.postgres_admin_password
      }

      env {
        name  = "SPRING_JPA_HIBERNATE_DDL_AUTO"
        value = var.hibernate_ddl_auto
      }

      env {
        name  = "SPRING_PROFILES_ACTIVE"
        value = var.spring_profile
      }
    }

    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    ingress {
      allow_insecure_connections = false
      external_enabled           = true
      target_port                = var.app_port
      transport                  = "auto"

      traffic_weight {
        latest_revision = true
        percentage      = 100
      }
    }
  }

  depends_on = [azurerm_postgresql_flexible_server_database.app_db]
}

# Application Insights for monitoring
resource "azurerm_application_insights" "appinsights" {
  name                = "${var.app_name}-insights"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  application_type    = "web"
}
