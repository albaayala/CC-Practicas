terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "tfstate776115893"
    container_name       = "tfstate"
    key                  = "cc-practicas.tfstate"
    use_azuread_auth      = true
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}