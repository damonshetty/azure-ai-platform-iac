variable "name_prefix" { type = string }
variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "environment" { type = string }
variable "log_analytics_workspace_id" { type = string }
variable "private_endpoints_subnet_id" { type = string }
variable "acr_private_dns_zone_id" { type = string }
variable "infrastructure_subnet_id" { type = string }
variable "app_identity_id" { type = string }
variable "app_identity_client_id" { type = string }
variable "openai_endpoint" { type = string }
variable "chat_deployment_name" { type = string }
variable "embedding_deployment_name" { type = string }
variable "documents_blob_endpoint" { type = string }
variable "documents_container_name" { type = string }
variable "key_vault_uri" { type = string }
variable "app_insights_connection_string" {
  type      = string
  sensitive = true
}

variable "container_image" {
  description = "Image reference pinned by digest or commit tag, built by the pipeline."
  type        = string
  default     = "mcr.microsoft.com/k8se/quickstart:latest"
}

variable "internal_only" {
  description = "true = internal load balancer, API reachable only from the VNet."
  type        = bool
  default     = false
}

variable "create_container_registry" {
  type    = bool
  default = true
}

variable "container_registry_name" {
  type    = string
  default = "acrragapidemo"
}

variable "container_registry_sku" {
  description = "Basic or Standard keep the registry public (pull still needs Entra ID). Premium is needed for a private endpoint."
  type        = string
  default     = "Basic"
}

variable "min_replicas" {
  type    = number
  default = 0
}

variable "max_replicas" {
  type    = number
  default = 3
}

variable "cpu" {
  type    = number
  default = 0.25
}

variable "memory" {
  type    = string
  default = "0.5Gi"
}

variable "tags" {
  type    = map(string)
  default = {}
}
