variable "workspace_host" {
  type        = string
  description = "URL of the lab workspace."

  validation {
    condition     = can(regex("^https://adb-[0-9]+\\.[0-9]+\\.azuredatabricks\\.net/?$", var.workspace_host))
    error_message = "workspace_host must be an Azure Databricks workspace URL."
  }
}

variable "databricks_profile" {
  type        = string
  description = "Databricks CLI profile for this workspace."
}

variable "databricks_account_id" {
  type        = string
  description = "Expected Databricks account id."
}

variable "warehouse_id" {
  type        = string
  description = "Serverless SQL warehouse that runs the table and view statements."
}

variable "catalog_name" {
  type        = string
  description = "Existing Unity Catalog catalog."
}

variable "schema_name" {
  type    = string
  default = "dbx_lab"
}

variable "entra_groups" {
  type        = map(string)
  description = "Entra group object id per group key, from the entra stack output group_object_ids."
}

variable "reports" {
  type = map(object({
    groups = set(string)
    kpis   = list(string)
  }))
  description = "One view per report: groups that may select it and KPI columns it offers."
  default = {
    sales_overview = {
      groups = ["customer-service", "controlling"]
      kpis   = ["revenue"]
    }
    margin = {
      groups = ["controlling"]
      kpis   = ["revenue", "margin"]
    }
  }

  validation {
    condition     = alltrue(flatten([for report in values(var.reports) : [for kpi in report.kpis : contains(["revenue", "margin"], kpi)]]))
    error_message = "kpis must be columns of the sales table: revenue, margin."
  }

  validation {
    condition     = alltrue([for name in keys(var.reports) : can(regex("^[a-z][a-z0-9_]*$", name))])
    error_message = "Report names use lowercase letters, digits and underscores."
  }
}
