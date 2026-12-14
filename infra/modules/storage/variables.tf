variable "storage_account_name" {
  description = "Globally unique, 3-24 lowercase letters and numbers."
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3-24 lowercase letters or digits."
  }
}

variable "resource_group_name" { type = string }
variable "location" { type = string }

variable "replication_type" {
  description = "LRS for dev, ZRS for prod."
  type        = string
  default     = "LRS"
}

variable "tags" {
  type    = map(string)
  default = {}
}

variable "log_analytics_workspace_id" {
  type = string
}
