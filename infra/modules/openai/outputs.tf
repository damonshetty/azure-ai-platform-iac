output "id" {
  value = azurerm_cognitive_account.openai.id
}

output "endpoint" {
  value = azurerm_cognitive_account.openai.endpoint
}

output "chat_deployment_name" {
  value = azurerm_cognitive_deployment.chat.name
}

output "embedding_deployment_name" {
  value = azurerm_cognitive_deployment.embedding.name
}

output "public_network_access_enabled" {
  value = azurerm_cognitive_account.openai.public_network_access_enabled
}

output "local_auth_enabled" {
  value = azurerm_cognitive_account.openai.local_auth_enabled
}
