variable "name_prefix" { type = string }
variable "resource_group_id" { type = string }

variable "monthly_amount" {
  description = "Monthly budget in the billing currency."
  type        = number
}

variable "alert_thresholds" {
  type    = list(number)
  default = [50, 80, 100]
}

variable "start_date" {
  description = "First day of a month, RFC3339."
  type        = string
  default     = "2026-12-01T00:00:00Z"
}

variable "alert_email" {
  type = string
}
