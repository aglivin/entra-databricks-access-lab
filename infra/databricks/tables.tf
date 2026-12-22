locals {
  tables = {
    sales = {
      comment = "Synthetic monthly sales per company"
      columns = { company = "string", month = "date", revenue = "decimal(12,2)", margin = "decimal(12,2)" }
    }
    rule_group_report = {
      comment = "Which group may see which KPI of which report"
      columns = { group_name = "string", report = "string", kpi = "string" }
    }
    rule_person_company = {
      comment = "Which person may see rows of which company"
      columns = { user_name = "string", company = "string" }
    }
  }
}

resource "databricks_schema" "lab" {
  catalog_name = var.catalog_name
  name         = var.schema_name
  comment      = "Synthetic access lab"
}

resource "databricks_sql_table" "data" {
  for_each = local.tables

  catalog_name = databricks_schema.lab.catalog_name
  schema_name  = databricks_schema.lab.name
  name         = each.key
  table_type   = "MANAGED"
  warehouse_id = var.warehouse_id
  comment      = each.value.comment

  dynamic "column" {
    for_each = each.value.columns

    content {
      name = column.key
      type = column.value
    }
  }
}
