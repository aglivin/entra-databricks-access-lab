output "workspace_host" {
  value = "https://${azurerm_databricks_workspace.lab.workspace_url}"
}

output "workspace_id" {
  value = azurerm_databricks_workspace.lab.workspace_id
}
