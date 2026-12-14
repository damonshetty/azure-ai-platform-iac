variable "name" {
  description = "Short name of the target, e.g. openai-ragapi-dev."
  type        = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "subnet_id" {
  type = string
}

variable "target_resource_id" {
  type = string
}

variable "subresource_name" {
  description = "Private link sub-resource: account (OpenAI), vault (Key Vault), blob (Storage), registry (ACR)."
  type        = string
}

variable "private_dns_zone_ids" {
  type = list(string)
}

variable "tags" {
  type    = map(string)
  default = {}
}
