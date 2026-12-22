mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id       = "11111111-1111-1111-1111-111111111111"
      subscription_id = "22222222-2222-2222-2222-222222222222"
      object_id       = "33333333-3333-3333-3333-333333333333"
    }
  }
}

variables {
  tenant_id            = "11111111-1111-1111-1111-111111111111"
  subscription_id      = "22222222-2222-2222-2222-222222222222"
  storage_account_name = "stdbxlabtest"
  budget_email         = "you@example.com"
}

run "state_storage_and_budget" {
  command = plan

  assert {
    condition     = azurerm_storage_account.state.shared_access_key_enabled == false
    error_message = "State storage must not allow shared keys."
  }

  assert {
    condition     = azurerm_consumption_budget_subscription.lab.amount == 5
    error_message = "Budget must be 5."
  }
}

run "wrong_tenant_fails" {
  command = plan

  variables {
    tenant_id = "99999999-9999-9999-9999-999999999999"
  }

  expect_failures = [terraform_data.tenant_guard]
}
