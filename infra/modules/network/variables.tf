variable "name_prefix" {
  description = "Prefix used in resource names, e.g. ragapi-dev."
  type        = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["10.20.0.0/16"]
}

variable "container_apps_subnet_prefix" {
  description = "Must be at least /23 for a consumption-only Container Apps environment."
  type        = string
  default     = "10.20.0.0/23"
}

variable "private_endpoints_subnet_prefix" {
  type    = string
  default = "10.20.2.0/24"
}

variable "tags" {
  type    = map(string)
  default = {}
}
