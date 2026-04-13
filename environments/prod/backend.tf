# Backend Configuration for Production Environment
# This file sets up remote state storage for the prod environment
# Uncomment to enable remote backend

terraform {
  # Uncomment below to use Azure Storage for state management
  # backend "azurerm" {
  #   resource_group_name  = "terraform-state-rg"
  #   storage_account_name = "terraformstateprod"
  #   container_name       = "tfstate"
  #   key                  = "prod.tfstate"
  # }

  # Or use local backend for development
  # backend "local" {
  #   path = "terraform.tfstate.prod"
  # }
}
