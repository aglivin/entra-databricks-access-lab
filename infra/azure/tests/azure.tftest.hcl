mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "11111111-1111-1111-1111-111111111111"
      subscription_id = "22222222-2222-2222-2222-222222222222"
    }
  }
}

variables {
  tenant_id       = "11111111-1111-1111-1111-111111111111"
  subscription_id = "22222222-2222-2222-2222-222222222222"
  role_assignments = {
    controlling = {
      group_object_id = "33333333-3333-3333-3333-333333333333"
      role            = "Reader"
    }
    engineers = {
      group_object_id = "44444444-4444-4444-4444-444444444444"
      role            = "Contributor"
    }
  }
}

run "premium_workspace_and_group_roles" {
  command = plan

  assert {
    condition     = azurerm_databricks_workspace.lab.sku == "premium"
    error_message = "Unity Catalog needs a premium workspace."
  }

  assert {
    condition     = length(azurerm_role_assignment.resource_group) == 2
    error_message = "One role assignment per entry is expected."
  }

  assert {
    condition     = length(azurerm_management_group.lab) == 0 && length(azurerm_role_assignment.management_group) == 0
    error_message = "The management group is off by default."
  }
}

run "owner_is_rejected" {
  command = plan

  variables {
    role_assignments = {
      bad = {
        group_object_id = "33333333-3333-3333-3333-333333333333"
        role            = "Owner"
      }
    }
  }

  expect_failures = [var.role_assignments]
}

run "wrong_subscription_fails" {
  command = plan

  variables {
    subscription_id = "99999999-9999-9999-9999-999999999999"
  }

  expect_failures = [terraform_data.tenant_guard]
}

run "wrong_tenant_fails" {
  command = plan

  variables {
    tenant_id = "99999999-9999-9999-9999-999999999999"
  }

  expect_failures = [terraform_data.tenant_guard]
}
