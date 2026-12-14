output "id" {
  value = azurerm_key_vault.this.id
}

output "vault_uri" {
  value = azurerm_key_vault.this.vault_uri
}

output "public_network_access_enabled" {
  value = azurerm_key_vault.this.public_network_access_enabled
}

output "rbac_authorization_enabled" {
  value = azurerm_key_vault.this.rbac_authorization_enabled
}

output "purge_protection_enabled" {
  value = azurerm_key_vault.this.purge_protection_enabled
}
