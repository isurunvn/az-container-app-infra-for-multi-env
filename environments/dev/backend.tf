# Backend Configuration for Development Environment
# This file sets up remote state storage for the dev environment
# Uncomment to enable remote backend

terraform {
  # Uncomment below to use Azure Storage for state management
  # backend "azurerm" {
  #   resource_group_name  = "terraform-state-rg"
  #   storage_account_name = "terraformstatedev"
  #   container_name       = "tfstate"
  #   key                  = "dev.tfstate"
  # }

  # Or use local backend for development
  # backend "local" {
  #   path = "terraform.tfstate.dev"
  # }
}
