resource "azuread_administrative_unit" "lab" {
  display_name = "${local.prefix}au"
}

resource "azuread_group" "in_admin_unit" {
  display_name            = "${local.prefix}au-team"
  security_enabled        = true
  prevent_duplicate_names = true
  administrative_unit_ids = [azuread_administrative_unit.lab.object_id]
}

resource "azuread_user" "delegate" {
  user_principal_name = "${local.prefix}delegate@${var.upn_domain}"
  mail_nickname       = "${local.prefix}delegate"
  display_name        = "Delegated Group Admin"
  password            = random_password.user["delegate"].result
}

resource "azuread_directory_role" "groups_administrator" {
  display_name = "Groups Administrator"
}

resource "azuread_administrative_unit_role_member" "delegate" {
  role_object_id                = azuread_directory_role.groups_administrator.object_id
  administrative_unit_object_id = azuread_administrative_unit.lab.object_id
  member_object_id              = azuread_user.delegate.object_id
}
