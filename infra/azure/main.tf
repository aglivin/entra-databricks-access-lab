data "azurerm_client_config" "current" {}

resource "terraform_data" "tenant_guard" {
  lifecycle {
    precondition {
      condition     = data.azurerm_client_config.current.tenant_id == var.tenant_id && data.azurerm_client_config.current.subscription_id == var.subscription_id
      error_message = "Signed in to another tenant or subscription than tenant_id and subscription_id."
    }
  }
}

resource "azurerm_resource_group" "lab" {
  name     = "rg-dbx-lab"
  location = var.location
}

resource "azurerm_databricks_workspace" "lab" {
  name                = "dbw-dbx-lab"
  resource_group_name = azurerm_resource_group.lab.name
  location            = azurerm_resource_group.lab.location
  sku                 = "premium"

  custom_parameters {
    no_public_ip = false
  }
}

resource "azurerm_management_group" "lab" {
  count = var.create_management_group ? 1 : 0

  display_name = "dbx-lab"
}

resource "azurerm_role_assignment" "resource_group" {
  for_each = var.role_assignments

  scope                = azurerm_resource_group.lab.id
  role_definition_name = each.value.role
  principal_id         = each.value.group_object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "management_group" {
  for_each = { for key, item in var.role_assignments : key => item if var.create_management_group && item.role == "Reader" }

  scope                = azurerm_management_group.lab[0].id
  role_definition_name = each.value.role
  principal_id         = each.value.group_object_id
  principal_type       = "Group"
}
