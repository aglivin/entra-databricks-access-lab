output "report_views" {
  value = { for key, view in databricks_sql_table.report : key => view.id }
}

output "view_definitions" {
  value = { for key, view in databricks_sql_table.report : key => view.view_definition }
}
