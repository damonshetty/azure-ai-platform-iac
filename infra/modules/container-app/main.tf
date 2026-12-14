# Container Apps environment with VNet integration, the RAG API container app, and an optional ACR.

resource "azurerm_container_registry" "this" {
  count                         = var.create_container_registry ? 1 : 0
  name                          = var.container_registry_name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = var.container_registry_sku
  admin_enabled                 = false
  public_network_access_enabled = var.container_registry_sku != "Premium"
  tags                          = var.tags
}

# Premium registries switch public access off, so the environment reaches them through a private endpoint.
resource "azurerm_private_endpoint" "acr" {
  count               = var.create_container_registry && var.container_registry_sku == "Premium" ? 1 : 0
  name                = "pe-acr-${var.name_prefix}"
  location            = var.location
  resource_group_name = var.resource_group_name
  subnet_id           = var.private_endpoints_subnet_id
  tags                = var.tags

  private_service_connection {
    name                           = "psc-acr-${var.name_prefix}"
    private_connection_resource_id = azurerm_container_registry.this[0].id
    subresource_names              = ["registry"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [var.acr_private_dns_zone_id]
  }
}

resource "azurerm_container_app_environment" "this" {
  name                           = "cae-${var.name_prefix}"
  location                       = var.location
  resource_group_name            = var.resource_group_name
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  infrastructure_subnet_id       = var.infrastructure_subnet_id
  internal_load_balancer_enabled = var.internal_only
  tags                           = var.tags
}

resource "azurerm_container_app" "api" {
  name                         = "ca-${var.name_prefix}"
  container_app_environment_id = azurerm_container_app_environment.this.id
  resource_group_name          = var.resource_group_name
  revision_mode                = "Single"
  tags                         = var.tags

  identity {
    type         = "UserAssigned"
    identity_ids = [var.app_identity_id]
  }

  dynamic "registry" {
    for_each = var.create_container_registry ? [1] : []
    content {
      server   = azurerm_container_registry.this[0].login_server
      identity = var.app_identity_id
    }
  }

  ingress {
    external_enabled = !var.internal_only
    target_port      = 8080
    transport        = "http"
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = var.min_replicas
    max_replicas = var.max_replicas

    http_scale_rule {
      name                = "http"
      concurrent_requests = "20"
    }

    container {
      name   = "rag-api"
      image  = var.container_image
      cpu    = var.cpu
      memory = var.memory

      liveness_probe {
        transport = "HTTP"
        path      = "/healthz"
        port      = 8080
      }

      readiness_probe {
        transport = "HTTP"
        path      = "/healthz"
        port      = 8080
      }

      # DefaultAzureCredential picks the user-assigned identity from AZURE_CLIENT_ID.
      env {
        name  = "AZURE_CLIENT_ID"
        value = var.app_identity_client_id
      }
      env {
        name  = "AZURE_OPENAI_ENDPOINT"
        value = var.openai_endpoint
      }
      env {
        name  = "AZURE_OPENAI_CHAT_DEPLOYMENT"
        value = var.chat_deployment_name
      }
      env {
        name  = "AZURE_OPENAI_EMBEDDING_DEPLOYMENT"
        value = var.embedding_deployment_name
      }
      env {
        name  = "DOCUMENTS_BLOB_ENDPOINT"
        value = var.documents_blob_endpoint
      }
      env {
        name  = "DOCUMENTS_CONTAINER"
        value = var.documents_container_name
      }
      env {
        name  = "KEY_VAULT_URI"
        value = var.key_vault_uri
      }
      env {
        name  = "APPLICATIONINSIGHTS_CONNECTION_STRING"
        value = var.app_insights_connection_string
      }
      env {
        name  = "ENVIRONMENT"
        value = var.environment
      }
    }
  }
}
