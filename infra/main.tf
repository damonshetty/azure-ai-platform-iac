locals {
  name_prefix = "${var.project}-${var.environment}"
  tags = merge({
    project     = var.project
    environment = var.environment
    managed_by  = "terraform"
    purpose     = "reference-showcase"
  }, var.extra_tags)
}

resource "azurerm_resource_group" "this" {
  name     = "rg-${local.name_prefix}"
  location = var.location
  tags     = local.tags
}

module "monitoring" {
  source              = "./modules/monitoring"
  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  retention_days      = var.log_retention_days
  sampling_percentage = var.app_insights_sampling_percentage
  alert_email         = var.alert_email
  tags                = local.tags
}

module "network" {
  source                          = "./modules/network"
  name_prefix                     = local.name_prefix
  location                        = azurerm_resource_group.this.location
  resource_group_name             = azurerm_resource_group.this.name
  vnet_address_space              = var.vnet_address_space
  container_apps_subnet_prefix    = var.container_apps_subnet_prefix
  private_endpoints_subnet_prefix = var.private_endpoints_subnet_prefix
  tags                            = local.tags
}

module "key_vault" {
  source                     = "./modules/key-vault"
  name_prefix                = local.name_prefix
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "storage" {
  source                     = "./modules/storage"
  storage_account_name       = var.storage_account_name
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  replication_type           = var.storage_replication_type
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  tags                       = local.tags
}

module "openai" {
  source                     = "./modules/openai"
  name_prefix                = local.name_prefix
  location                   = azurerm_resource_group.this.location
  resource_group_name        = azurerm_resource_group.this.name
  log_analytics_workspace_id = module.monitoring.log_analytics_workspace_id
  chat_model                 = var.chat_model
  tags                       = local.tags
}

# Private endpoints: one per service, each registered in its private DNS zone.
module "pe_openai" {
  source               = "./modules/private-endpoint"
  name                 = "openai-${local.name_prefix}"
  location             = azurerm_resource_group.this.location
  resource_group_name  = azurerm_resource_group.this.name
  subnet_id            = module.network.private_endpoints_subnet_id
  target_resource_id   = module.openai.id
  subresource_name     = "account"
  private_dns_zone_ids = [module.network.private_dns_zone_ids["openai"]]
  tags                 = local.tags
}

module "pe_key_vault" {
  source               = "./modules/private-endpoint"
  name                 = "kv-${local.name_prefix}"
  location             = azurerm_resource_group.this.location
  resource_group_name  = azurerm_resource_group.this.name
  subnet_id            = module.network.private_endpoints_subnet_id
  target_resource_id   = module.key_vault.id
  subresource_name     = "vault"
  private_dns_zone_ids = [module.network.private_dns_zone_ids["vault"]]
  tags                 = local.tags
}

module "pe_storage_blob" {
  source               = "./modules/private-endpoint"
  name                 = "blob-${local.name_prefix}"
  location             = azurerm_resource_group.this.location
  resource_group_name  = azurerm_resource_group.this.name
  subnet_id            = module.network.private_endpoints_subnet_id
  target_resource_id   = module.storage.id
  subresource_name     = "blob"
  private_dns_zone_ids = [module.network.private_dns_zone_ids["blob"]]
  tags                 = local.tags
}

module "identity" {
  source              = "./modules/identity"
  name_prefix         = local.name_prefix
  location            = azurerm_resource_group.this.location
  resource_group_name = azurerm_resource_group.this.name
  openai_account_id   = module.openai.id
  storage_account_id  = module.storage.id
  key_vault_id        = module.key_vault.id
  tags                = local.tags
}

module "container_app" {
  source                         = "./modules/container-app"
  name_prefix                    = local.name_prefix
  location                       = azurerm_resource_group.this.location
  resource_group_name            = azurerm_resource_group.this.name
  environment                    = var.environment
  log_analytics_workspace_id     = module.monitoring.log_analytics_workspace_id
  infrastructure_subnet_id       = module.network.container_apps_subnet_id
  private_endpoints_subnet_id    = module.network.private_endpoints_subnet_id
  acr_private_dns_zone_id        = module.network.private_dns_zone_ids["acr"]
  app_identity_id                = module.identity.app_identity_id
  app_identity_client_id         = module.identity.app_identity_client_id
  openai_endpoint                = module.openai.endpoint
  chat_deployment_name           = module.openai.chat_deployment_name
  embedding_deployment_name      = module.openai.embedding_deployment_name
  documents_blob_endpoint        = module.storage.blob_endpoint
  documents_container_name       = module.storage.documents_container_name
  key_vault_uri                  = module.key_vault.vault_uri
  app_insights_connection_string = module.monitoring.application_insights_connection_string
  container_image                = var.container_image
  container_registry_name        = var.container_registry_name
  container_registry_sku         = var.container_registry_sku
  internal_only                  = var.api_internal_only
  min_replicas                   = var.min_replicas
  max_replicas                   = var.max_replicas
  tags                           = local.tags
}

# Pull images from ACR with the app identity (AcrPull), so no registry password is stored.
resource "azurerm_role_assignment" "app_acr_pull" {
  scope                = module.container_app.container_registry_id
  role_definition_name = "AcrPull"
  principal_id         = module.identity.app_identity_principal_id
  principal_type       = "ServicePrincipal"
}

module "budget" {
  source            = "./modules/budget"
  name_prefix       = local.name_prefix
  resource_group_id = azurerm_resource_group.this.id
  monthly_amount    = var.monthly_budget
  alert_email       = var.alert_email
}
