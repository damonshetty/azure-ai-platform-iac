variable "subscription_id" {
  description = "Azure subscription id. Placeholder only; pass the real value at deploy time."
  type        = string
  default     = "<subscription-id>"
}

variable "project" {
  type    = string
  default = "ragapi"
}

variable "environment" {
  description = "dev or prod."
  type        = string
  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "location" {
  type    = string
  default = "uksouth"
}

variable "alert_email" {
  description = "Budget and alert recipient. Placeholder in committed tfvars."
  type        = string
  default     = "alerts@example.com"
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["10.20.0.0/16"]
}

variable "container_apps_subnet_prefix" {
  type    = string
  default = "10.20.0.0/23"
}

variable "private_endpoints_subnet_prefix" {
  type    = string
  default = "10.20.2.0/24"
}

variable "storage_account_name" {
  type = string
}

variable "storage_replication_type" {
  type    = string
  default = "LRS"
}

variable "container_registry_name" {
  type = string
}

variable "container_registry_sku" {
  type    = string
  default = "Basic"
}

variable "container_image" {
  type    = string
  default = "mcr.microsoft.com/k8se/quickstart:latest"
}

variable "api_internal_only" {
  type    = bool
  default = false
}

variable "min_replicas" {
  type    = number
  default = 0
}

variable "max_replicas" {
  type    = number
  default = 3
}


variable "log_retention_days" {
  type    = number
  default = 30
}

variable "app_insights_sampling_percentage" {
  type    = number
  default = 100
}

variable "monthly_budget" {
  type    = number
  default = 20
}

variable "chat_model" {
  type = object({
    name     = string
    version  = string
    capacity = number
  })
  default = {
    name     = "gpt-4.1-mini"
    version  = "2025-04-14"
    capacity = 10
  }
}

variable "extra_tags" {
  type    = map(string)
  default = {}
}
