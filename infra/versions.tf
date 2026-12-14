# Reference showcase for a securely networked AI service on Azure.
# Validated in CI only. Nothing here has been deployed: private endpoints and a VNet-integrated
# Container Apps environment cost money, and this is a free-trial subscription.
terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Remote state in Azure Storage (Entra ID auth, no storage key). Configured at init time with
  # backend.hcl, which is not committed. See backend.example.hcl.
  # backend "azurerm" {}
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = false
    }
  }
  subscription_id     = var.subscription_id
  storage_use_azuread = true
}
