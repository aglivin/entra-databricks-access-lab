output "group_object_ids" {
  value = { for key, group in azuread_group.lab : key => group.object_id }
}

output "user_principal_names" {
  value = concat([for user in azuread_user.lab : user.user_principal_name], [azuread_user.delegate.user_principal_name])
}

output "initial_passwords" {
  value     = { for key, password in random_password.user : key => password.result }
  sensitive = true
}
