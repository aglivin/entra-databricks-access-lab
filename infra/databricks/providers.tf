terraform {
  required_version = "~> 1.16"

  required_providers {
    databricks = {
      source  = "databricks/databricks"
      version = "~> 1.149"
    }
  }

  backend "azurerm" {}
}

provider "databricks" {
  host    = var.workspace_host
  profile = var.databricks_profile
}
