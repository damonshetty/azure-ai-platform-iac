output "fqdn" {
  value = azurerm_container_app.api.ingress[0].fqdn
}

output "environment_id" {
  value = azurerm_container_app_environment.this.id
}

output "container_registry_id" {
  value = var.create_container_registry ? azurerm_container_registry.this[0].id : null
}

output "container_registry_login_server" {
  value = var.create_container_registry ? azurerm_container_registry.this[0].login_server : null
}
