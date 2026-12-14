# Dev: cheapest safe settings. Placeholder values only.
subscription_id = "<subscription-id>"
environment     = "dev"
location        = "uksouth"
alert_email     = "alerts@example.com"

storage_account_name     = "stragapidevdemo"
storage_replication_type = "LRS"
container_registry_name  = "acrragapidevdemo"
container_registry_sku   = "Basic"

api_internal_only  = false
min_replicas       = 0
max_replicas       = 2
log_retention_days = 30
monthly_budget     = 10

vnet_address_space              = ["10.20.0.0/16"]
container_apps_subnet_prefix    = "10.20.0.0/23"
private_endpoints_subnet_prefix = "10.20.2.0/24"
