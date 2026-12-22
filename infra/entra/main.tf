data "azuread_client_config" "current" {}

resource "terraform_data" "tenant_guard" {
  lifecycle {
    precondition {
      condition     = data.azuread_client_config.current.tenant_id == var.tenant_id
      error_message = "Signed in to another tenant than tenant_id."
    }
  }
}

locals {
  prefix = "dbx-lab-"
  users  = { for row in csvdecode(file("${path.module}/../../data/users.csv")) : row.alias => row }
  groups = merge(var.groups, { "customer-service" = var.customer_service_rule })

  memberships = var.manage_assigned_members ? {
    for pair in flatten([
      for group, aliases in var.assigned_members : [
        for alias in aliases : { group = group, alias = alias }
      ]
    ]) : "${pair.group}/${pair.alias}" => pair
  } : {}
}

resource "random_password" "user" {
  for_each = setunion(keys(local.users), ["delegate"])

  length      = 24
  min_lower   = 2
  min_upper   = 2
  min_numeric = 2
  min_special = 2
}

resource "azuread_user" "lab" {
  for_each = local.users

  user_principal_name = "${local.prefix}${each.key}@${var.upn_domain}"
  mail_nickname       = "${local.prefix}${each.key}"
  display_name        = each.value.display_name
  department          = each.value.department
  account_enabled     = tobool(each.value.enabled)
  password            = random_password.user[each.key].result

  lifecycle {
    ignore_changes = [department, account_enabled]
  }
}

resource "azuread_group" "lab" {
  for_each = local.groups

  display_name            = "${local.prefix}${each.key}"
  security_enabled        = true
  prevent_duplicate_names = true
  types                   = each.value == "" ? [] : ["DynamicMembership"]

  dynamic "dynamic_membership" {
    for_each = each.value == "" ? [] : [each.value]

    content {
      enabled = true
      rule    = dynamic_membership.value
    }
  }
}

resource "azuread_group_member" "assigned" {
  for_each = local.memberships

  group_object_id  = azuread_group.lab[each.value.group].object_id
  member_object_id = azuread_user.lab[each.value.alias].object_id

  lifecycle {
    precondition {
      condition     = local.groups[each.value.group] == ""
      error_message = "Members can only be assigned to a group without a rule."
    }
  }
}
