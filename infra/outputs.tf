output "resource_group" {
  value = azurerm_resource_group.this.name
}

output "api_fqdn" {
  value = module.container_app.fqdn
}

output "openai_endpoint" {
  description = "Public DNS name; resolves to the private endpoint IP from inside the VNet."
  value       = module.openai.endpoint
}

output "key_vault_uri" {
  value = module.key_vault.vault_uri
}

output "app_identity_client_id" {
  value = module.identity.app_identity_client_id
}

output "container_registry" {
  value = module.container_app.container_registry_login_server
}

output "private_endpoint_ips" {
  value = {
    openai = module.pe_openai.private_ip
    vault  = module.pe_key_vault.private_ip
    blob   = module.pe_storage_blob.private_ip
  }
}

# Security posture, exposed so the plan-only tests in tests/ can assert it in CI.
output "security_posture" {
  value = {
    openai_public_network_access_enabled    = module.openai.public_network_access_enabled
    openai_local_auth_enabled               = module.openai.local_auth_enabled
    key_vault_public_network_access_enabled = module.key_vault.public_network_access_enabled
    key_vault_rbac_enabled                  = module.key_vault.rbac_authorization_enabled
    key_vault_purge_protection_enabled      = module.key_vault.purge_protection_enabled
    storage_public_network_access_enabled   = module.storage.public_network_access_enabled
    storage_shared_access_key_enabled       = module.storage.shared_access_key_enabled
    storage_replication_type                = module.storage.replication_type
  }
}
