variable "tenant_id" {
  type        = string
  description = "Expected Entra tenant id."
}

variable "upn_domain" {
  type        = string
  description = "Verified domain of the tenant, for example yourname.onmicrosoft.com."
}

variable "customer_service_rule" {
  type        = string
  description = "Membership rule of the customer-service group."
  default     = "(user.accountEnabled -eq true) and (user.department -startsWith \"Customer Service\")"

  validation {
    condition     = var.customer_service_rule != ""
    error_message = "customer-service is a dynamic group and needs a rule."
  }
}

variable "groups" {
  type        = map(string)
  description = "Further groups: key is the name without prefix, value is the membership rule, empty means assigned."
  default = {
    controlling = ""
  }
}

variable "assigned_members" {
  type        = map(set(string))
  description = "User aliases from data/users.csv per assigned group."
  default = {
    controlling = ["carla"]
  }
}

variable "manage_assigned_members" {
  type        = bool
  description = "Set to false when another identity system fills the assigned groups."
  default     = true
}
