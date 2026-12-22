variable "tenant_id" {
  type        = string
  description = "Expected Entra tenant id."
}

variable "subscription_id" {
  type        = string
  description = "Expected Azure subscription id."
}

variable "location" {
  type    = string
  default = "westeurope"
}

variable "create_management_group" {
  type        = bool
  description = "Creates an empty management group and repeats the Reader assignments on it."
  default     = false
}

variable "role_assignments" {
  type = map(object({
    group_object_id = string
    role            = string
  }))
  description = "Azure role per Entra group."
  default     = {}

  validation {
    condition     = alltrue([for item in values(var.role_assignments) : contains(["Reader", "Contributor"], item.role)])
    error_message = "role must be Reader or Contributor."
  }
}
