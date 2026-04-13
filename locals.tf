locals {
  common_tags = {
    Environment = var.spring_profile
    Application = var.app_name
    ManagedBy   = "Terraform"
    CreatedAt   = timestamp()
  }
}
