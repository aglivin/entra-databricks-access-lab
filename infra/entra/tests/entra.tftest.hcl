mock_provider "azuread" {
  mock_data "azuread_client_config" {
    defaults = {
      tenant_id = "11111111-1111-1111-1111-111111111111"
    }
  }

  mock_resource "azuread_administrative_unit" {
    defaults = {
      object_id = "44444444-4444-4444-4444-444444444444"
    }
  }

  mock_resource "azuread_directory_role" {
    defaults = {
      object_id = "55555555-5555-5555-5555-555555555555"
    }
  }

  mock_resource "azuread_user" {
    defaults = {
      object_id = "66666666-6666-6666-6666-666666666666"
    }
  }

  mock_resource "azuread_group" {
    defaults = {
      object_id = "77777777-7777-7777-7777-777777777777"
    }
  }
}

mock_provider "random" {}

variables {
  tenant_id  = "11111111-1111-1111-1111-111111111111"
  upn_domain = "example.onmicrosoft.com"
}

run "dynamic_and_assigned_groups" {
  command = plan

  assert {
    condition     = azuread_group.lab["customer-service"].types == toset(["DynamicMembership"])
    error_message = "customer-service must be dynamic."
  }

  assert {
    condition     = azuread_group.lab["customer-service"].dynamic_membership[0].rule == var.customer_service_rule
    error_message = "customer-service must carry the rule."
  }

  assert {
    condition     = length(azuread_group.lab["controlling"].dynamic_membership) == 0
    error_message = "controlling must have no rule."
  }

  assert {
    condition     = keys(azuread_group_member.assigned) == ["controlling/carla"]
    error_message = "Assigned membership must come from assigned_members."
  }

  assert {
    condition     = length(azuread_user.lab) == 5
    error_message = "Five synthetic users are expected."
  }
}

run "external_system_owns_members" {
  command = plan

  variables {
    manage_assigned_members = false
  }

  assert {
    condition     = length(azuread_group_member.assigned) == 0
    error_message = "No membership may be managed."
  }
}

run "delegated_admin_is_scoped_to_admin_unit" {
  command = apply

  assert {
    condition     = azuread_administrative_unit_role_member.delegate.administrative_unit_object_id == azuread_administrative_unit.lab.object_id
    error_message = "The role must be scoped to the administrative unit."
  }

  assert {
    condition     = contains(azuread_group.in_admin_unit.administrative_unit_ids, azuread_administrative_unit.lab.object_id)
    error_message = "The extra group must be inside the administrative unit."
  }
}

run "wrong_tenant_fails" {
  command = plan

  variables {
    tenant_id = "99999999-9999-9999-9999-999999999999"
  }

  expect_failures = [terraform_data.tenant_guard]
}
