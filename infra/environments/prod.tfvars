# Prod: internal-only API, zone-redundant storage, longer log retention.
subscription_id = "<subscription-id>"
environment     = "prod"
location        = "uksouth"
alert_email     = "alerts@example.com"

storage_account_name     = "stragapiproddemo"
storage_replication_type = "ZRS"
container_registry_name  = "acrragapiproddemo"
container_registry_sku   = "Premium" # needed for an ACR private endpoint (see docs/decisions.md)

api_internal_only                = true
min_replicas                     = 1
max_replicas                     = 5
log_retention_days               = 90
app_insights_sampling_percentage = 50
monthly_budget                   = 50

vnet_address_space              = ["10.30.0.0/16"]
container_apps_subnet_prefix    = "10.30.0.0/23"
private_endpoints_subnet_prefix = "10.30.2.0/24"
