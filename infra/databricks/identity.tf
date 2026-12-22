data "databricks_workspace_iam_external_group_v2" "group" {
  for_each = var.entra_groups

  name = "external-groups/${each.value}"

  lifecycle {
    postcondition {
      condition     = self.account_id == var.databricks_account_id
      error_message = "The workspace belongs to another Databricks account than databricks_account_id."
    }
  }
}

resource "databricks_permission_assignment" "group" {
  for_each = var.entra_groups

  principal_id = data.databricks_workspace_iam_external_group_v2.group[each.key].internal_id
  permissions  = ["USER"]
}
