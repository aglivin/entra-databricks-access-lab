locals {
  table_names = {
    for key, table in databricks_sql_table.data : key => "`${table.catalog_name}`.`${table.schema_name}`.`${table.name}`"
  }

  group_grants = {
    for pair in flatten([
      for report, config in var.reports : [
        for group in config.groups : { report = report, group = group }
      ]
    ]) : "${pair.report}/${pair.group}" => pair
  }
}

resource "databricks_sql_table" "report" {
  for_each = var.reports

  catalog_name = databricks_schema.lab.catalog_name
  schema_name  = databricks_schema.lab.name
  name         = "report_${each.key}"
  table_type   = "VIEW"
  warehouse_id = var.warehouse_id

  view_definition = templatefile("${path.module}/report_view.sql.tftpl", {
    report = each.key
    kpis   = each.value.kpis
    tables = local.table_names
  })
}

resource "databricks_grant" "catalog" {
  for_each = var.entra_groups

  catalog    = var.catalog_name
  principal  = data.databricks_workspace_iam_external_group_v2.group[each.key].display_name
  privileges = ["USE_CATALOG"]

  depends_on = [databricks_permission_assignment.group]
}

resource "databricks_grant" "schema" {
  for_each = var.entra_groups

  schema     = databricks_schema.lab.id
  principal  = data.databricks_workspace_iam_external_group_v2.group[each.key].display_name
  privileges = ["USE_SCHEMA"]

  depends_on = [databricks_permission_assignment.group]
}

resource "databricks_grant" "report" {
  for_each = local.group_grants

  table      = databricks_sql_table.report[each.value.report].id
  principal  = data.databricks_workspace_iam_external_group_v2.group[each.value.group].display_name
  privileges = ["SELECT"]

  depends_on = [databricks_permission_assignment.group]
}
