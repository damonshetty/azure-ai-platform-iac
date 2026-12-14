variable "name_prefix" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }

variable "retention_days" {
  type    = number
  default = 30
}

variable "daily_quota_gb" {
  description = "Daily ingestion cap in GB. 0.2 GB/day stays within the 5 GB/month free grant."
  type        = number
  default     = 0.2
}

variable "sampling_percentage" {
  type    = number
  default = 100
}

variable "alert_email" {
  description = "Placeholder address for alerts. Real addresses are passed at deploy time, never committed."
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
