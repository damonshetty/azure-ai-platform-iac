output "id" {
  value = azurerm_storage_account.this.id
}

output "blob_endpoint" {
  value = azurerm_storage_account.this.primary_blob_endpoint
}

output "documents_container_name" {
  value = azurerm_storage_container.documents.name
}

output "public_network_access_enabled" {
  value = azurerm_storage_account.this.public_network_access_enabled
}

output "shared_access_key_enabled" {
  value = azurerm_storage_account.this.shared_access_key_enabled
}

output "replication_type" {
  value = azurerm_storage_account.this.account_replication_type
}
