mock_provider "databricks" {
  mock_data "databricks_workspace_iam_external_group_v2" {
    defaults = {
      account_id   = "11111111-1111-1111-1111-111111111111"
      internal_id  = "1001"
      display_name = "dbx-lab-group"
    }
  }
}

variables {
  workspace_host        = "https://adb-1234567890123456.7.azuredatabricks.net"
  databricks_profile    = "mock"
  databricks_account_id = "11111111-1111-1111-1111-111111111111"
  warehouse_id          = "mockwarehouse"
  catalog_name          = "lab"
  entra_groups = {
    "customer-service" = "22222222-2222-2222-2222-222222222222"
    "controlling"      = "33333333-3333-3333-3333-333333333333"
  }
}

run "baseline" {
  command = plan

  assert {
    condition     = keys(databricks_sql_table.report) == ["margin", "sales_overview"]
    error_message = "One view per report is expected."
  }

  assert {
    condition     = length(databricks_grant.report) == 3
    error_message = "One SELECT grant per report and group is expected."
  }

  assert {
    condition     = strcontains(databricks_sql_table.report["margin"].view_definition, "array_contains(a.kpis, 'margin') THEN s.margin END AS margin")
    error_message = "A KPI must be NULL unless a rule allows it."
  }

  assert {
    condition     = !strcontains(databricks_sql_table.report["sales_overview"].view_definition, "s.margin")
    error_message = "sales_overview must not expose margin."
  }
}

run "new_report_only_adds" {
  command = plan

  variables {
    reports = {
      sales_overview = { groups = ["customer-service", "controlling"], kpis = ["revenue"] }
      margin         = { groups = ["controlling"], kpis = ["revenue", "margin"] }
      service        = { groups = ["customer-service"], kpis = ["revenue"] }
    }
  }

  assert {
    condition     = setsubtract(keys(databricks_sql_table.report), keys(run.baseline.view_definitions)) == toset(["service"])
    error_message = "Only the new report may be added."
  }

  assert {
    condition     = alltrue([for key, sql in run.baseline.view_definitions : databricks_sql_table.report[key].view_definition == sql])
    error_message = "Existing views must not change."
  }

  assert {
    condition     = length(databricks_grant.report) == 4 && length(databricks_grant.schema) == 2
    error_message = "Only one new grant is expected."
  }
}

run "wrong_account_fails" {
  command = plan

  variables {
    databricks_account_id = "99999999-9999-9999-9999-999999999999"
  }

  expect_failures = [data.databricks_workspace_iam_external_group_v2.group]
}

run "foreign_host_is_rejected" {
  command = plan

  variables {
    workspace_host = "https://example.com"
  }

  expect_failures = [var.workspace_host]
}
