variable "name_prefix" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "openai_account_id" { type = string }
variable "storage_account_id" { type = string }
variable "key_vault_id" { type = string }

variable "container_registry_id" {
  type    = string
  default = null
}

variable "tags" {
  type    = map(string)
  default = {}
}
