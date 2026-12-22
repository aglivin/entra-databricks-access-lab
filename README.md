# entra-databricks-access-lab

A small lab with synthetic data. The question: can Microsoft Entra ID groups drive access to Databricks reports?

- Terraform manages structure: users for the lab, groups, roles, workspace, tables, views, grants.
- Row rules and KPI rules are data. They live in `sql/load_rules.sql`, not in Terraform.
- Status: code and mock tests only. Nothing was applied to a real tenant yet.

```mermaid
flowchart LR
  U[Users with department] -->|membership rule| D[Dynamic group]
  A[Assigned membership] --> S[Assigned group]
  D --> AIM[Automatic identity management]
  S --> AIM
  AIM --> W[Databricks account group]
  W -->|SELECT grant| V[Report views]
  R[Rule tables] --> V
  T[Sales table] --> V
  V --> P[Signed-in person]
```

## Stacks

| Stack | State | Creates |
|---|---|---|
| `infra/bootstrap` | local | state storage account without shared keys, blob role for you, budget alert of 5 |
| `infra/entra` | azurerm backend | 5 synthetic users, dynamic and assigned groups, administrative unit, delegated group admin |
| `infra/azure` | azurerm backend | resource group, premium Databricks workspace, roles for groups, optional management group |
| `infra/databricks` | azurerm backend | groups in the workspace, schema, tables, one view per report, grants |

Every stack refuses a wrong target:

- `bootstrap` and `azure` compare the signed-in tenant and subscription with `tenant_id` and `subscription_id`.
- `entra` compares the signed-in tenant with `tenant_id`.
- `databricks` needs an explicit `workspace_host` and `databricks_profile`. It compares the account id returned for each group with `databricks_account_id`. That read already provisions the group in the account before the check can fail.

## Prerequisites

- Terraform 1.16, Azure CLI, Databricks CLI.
- An Azure subscription where you are Owner, in a tenant where you are Global Administrator. Use a private test tenant.
- Microsoft Entra ID P1 or P2 (a trial is enough). [Dynamic groups need P1](https://learn.microsoft.com/en-us/entra/identity/users/groups-dynamic-membership). [Each administrator of an administrative unit needs P1](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/administrative-units#license-requirements), so assign a license to the delegate user.
- Databricks account admin.
- [Automatic identity management](https://learn.microsoft.com/en-us/azure/databricks/admin/users-groups/automatic-identity-management) (AIM) on. It is on by default for accounts created after August 1, 2025.
- A serverless SQL warehouse and a Unity Catalog catalog where you may create a schema.

## How to run

For every stack: copy `terraform.tfvars.example` to `terraform.tfvars` and fill it in. These files are ignored by git.

1. `az login --tenant <tenant-id>` and `az account set --subscription <subscription-id>`.
2. In `infra/bootstrap`: `terraform init`, then `terraform apply`. Keep the local state file.
3. In each other stack: copy `backend.hcl.example` to `backend.hcl`, fill it in, run `terraform init -backend-config=backend.hcl`. A new role assignment can need some minutes before the state is writable.
4. `infra/entra`: `terraform apply`. Read the start passwords with `terraform output -json initial_passwords`.
5. `infra/azure`: put group object ids into `role_assignments`, then `terraform apply`.
6. In the account console check that AIM is on. Run `databricks auth login --host <workspace-url> --profile dbx-lab`.
7. `infra/databricks`: put `group_object_ids` into `entra_groups`, then `terraform apply`.
8. In the workspace, give the lab groups `Can use` on the SQL warehouse. This lab does not manage that permission.
9. Edit the first statements of `sql/load_rules.sql` and run the file in the SQL editor.

Do not give a group whose members test reports the Azure `Contributor` role. Azure `Contributor` or `Owner` can make a user a [workspace admin](https://learn.microsoft.com/en-us/azure/databricks/admin/admin-concepts). The exact scope that triggers this for a resource group is not verified here.

`terraform test` in each stack runs with mock providers and needs no cloud access.

## Use cases

| # | Case | How to test | Expected | Result |
|---|---|---|---|---|
| 1 | A person moves department | Change the department of `dbx-lab-anna` to `Sales` in the Entra portal. Do not change Terraform. | Anna leaves `customer-service` and loses the report. | not run yet |
| 2 | An account is disabled | Block sign-in for `dbx-lab-ben` in the Entra portal. | Ben cannot sign in. The default rule also removes him from the group. | not run yet |
| 3 | A department is misspelled | `dbx-lab-kira` has `Kundensupport`. Check the group. Then set `customer_service_rule` (below) and apply `infra/entra`. | First Kira is missing, then she is a member. | not run yet |
| 4 | A new report | Add a key to `reports`, run `terraform plan` in `infra/databricks`. | Only additions: one view and its grants. | not run yet |
| 5 | A grant is removed by hand | Revoke `SELECT` on a view, run `terraform plan`, then `apply`. | Plan shows the missing grant, apply restores it. | not run yet |
| 6 | Rows and KPIs per rule table | Sign in as a lab user in a private browser window and query both views. | Only own companies. `margin` view is for Controlling only. | not run yet |
| 7 | Group admin scoped to one unit | Sign in as `dbx-lab-delegate`. Create a group in `dbx-lab-au`. Try to set and edit a dynamic rule. Try the same outside the unit. | Group creation inside the unit works, outside fails. Rule editing: unknown. | not run yet |
| 8 | Another system fills the assigned group | Run `terraform state rm 'azuread_group_member.assigned'`, set `manage_assigned_members = false`, apply. Then add a member by another tool. | Plan neither adds nor removes members. Databricks grants stay the same. | not run yet |
| 9 | Delay from Entra to Databricks | Note the time of an Entra change. Sign in again and query until the result changes. | Unknown. Measure it. | not run yet |

Rule for case 3, in `infra/entra/terraform.tfvars`:

```
customer_service_rule = "(user.accountEnabled -eq true) and ((user.department -startsWith \"Customer Service\") or (user.department -eq \"Kundensupport\"))"
```

Notes on the cases:

- Terraform sets `department` and `account_enabled` only when it creates a user. Later changes in Entra stay. So `enabled` in `data/users.csv` has no effect on existing users.
- Case 8: run `terraform state rm` first. Without it, `manage_assigned_members = false` makes Terraform delete the memberships it created.
- Case 9 has two delays. Entra processes dynamic membership first, and this [can take hours](https://learn.microsoft.com/en-us/entra/identity/users/groups-create-rule). Databricks then [refreshes memberships](https://learn.microsoft.com/en-us/azure/databricks/admin/users-groups/automatic-identity-management#how-group-membership-sync-works) at browser sign-in. For tokens and jobs it refreshes after 10 to 40 minutes in the background, and before the request after 40 minutes.
- Case 7: Microsoft documents that a unit-scoped admin can [create and delete groups](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/administrative-units#currently-supported-scenarios) in the unit. Editing a dynamic rule in this scope was not verified.

## How the views work

Terraform creates the tables and the views through the SQL warehouse (`databricks_sql_table`). The views can exist before the tables have data, so one apply is enough and one SQL file loads the data.

A view reads the rule tables with [`is_account_group_member()`](https://learn.microsoft.com/en-us/azure/databricks/sql/language-manual/functions/is_account_group_member) and `current_user()`, a [dynamic view](https://learn.microsoft.com/en-us/azure/databricks/views/dynamic):

- no group rule for the report: no rows;
- no person rule for a company: no rows of that company;
- no KPI rule: the KPI is `NULL`.

Users get `SELECT` on the views only, not on the tables. The view SQL was not run on a warehouse yet.

Other limits:

- The group data source [creates the account group on read](https://registry.terraform.io/providers/databricks/databricks/latest/docs/data-sources/workspace_iam_external_group_v2), so `plan` already has a side effect. [`databricks_permission_assignment`](https://registry.terraform.io/providers/databricks/databricks/latest/docs/resources/permission_assignment) then adds the group to the workspace.
- Views and grants use the group display name. A renamed Entra group [does not rename in Databricks at once](https://learn.microsoft.com/en-us/azure/databricks/admin/users-groups/automatic-identity-management#known-behaviors-and-limitations). Update the rule table after a rename.
- A change of table columns recreates the table. Run the SQL file again.
- Start passwords are in the Terraform state. Protect the storage account.

## Costs

- The budget sends alerts. It does not stop spending.
- The serverless SQL warehouse is billed while it runs. Set a short auto stop.
- The workspace is created with `no_public_ip = false`, to avoid the [NAT gateway that secure cluster connectivity adds](https://learn.microsoft.com/en-us/azure/databricks/security/network/classic/secure-cluster-connectivity). This is a lab setting. Do not copy it to real workspaces.
- Exact monthly cost: unknown. Check Cost Management after the first day.

## Destroy

Order: `infra/databricks`, `infra/azure`, `infra/entra`, then `infra/bootstrap`.

- Delete groups that the delegate created by hand.
- Terraform does not delete the account groups that the data source created. Remove them in the Databricks account console.
- Stop or cancel the Entra trial if you do not need it.
