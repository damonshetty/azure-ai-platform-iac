output "vnet_id" {
  value = azurerm_virtual_network.this.id
}

output "container_apps_subnet_id" {
  value = azurerm_subnet.container_apps.id
}

output "private_endpoints_subnet_id" {
  value = azurerm_subnet.private_endpoints.id
}

output "private_dns_zone_ids" {
  description = "Map of openai, vault, blob and acr to private DNS zone ids."
  value       = { for k, z in azurerm_private_dns_zone.this : k => z.id }
}
