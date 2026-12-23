terraform {
  required_version = ">=1.15.8"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.14"
    }
  }
  backend "azurerm" {
    resource_group_name  = "rg-tf-backend"
    storage_account_name = "tfbackendaichat"
    container_name       = "backend"
    key                  = "rig-ai.tf.state"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {
    recovery_service {
      purge_protected_items_from_vault_on_destroy          = true
      vm_backup_stop_protection_and_retain_data_on_destroy = false
    }
  }
}
