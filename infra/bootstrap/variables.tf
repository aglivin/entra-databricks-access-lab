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

variable "storage_account_name" {
  type        = string
  description = "Globally unique name for the state storage account, 3-24 lowercase letters and digits."
}

variable "budget_email" {
  type        = string
  description = "Receiver of the budget alert."
}

variable "budget_amount" {
  type        = number
  description = "Monthly budget in the billing currency of the subscription."
  default     = 5
}
