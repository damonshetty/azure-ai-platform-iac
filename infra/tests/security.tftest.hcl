# Plan-only tests with a mocked Azure provider. No login, no Azure calls, no apply.
# They lock in the security choices: no public access, no keys, least-privilege settings per environment.

mock_provider "azurerm" {
  mock_data "azurerm_client_config" {
    defaults = {
      tenant_id = "00000000-0000-0000-0000-000000000000"
      object_id = "00000000-0000-0000-0000-000000000000"
    }
  }
}

variables {
  subscription_id = "00000000-0000-0000-0000-000000000000"
}

run "dev_is_private_and_keyless" {
  command = plan

  variables {
    environment             = "dev"
    storage_account_name    = "stragapidevdemo"
    container_registry_name = "acrragapidevdemo"
  }

  assert {
    condition     = output.security_posture.openai_public_network_access_enabled == false
    error_message = "Azure OpenAI must not be reachable from the public internet."
  }

  assert {
    condition     = output.security_posture.openai_local_auth_enabled == false
    error_message = "Azure OpenAI API keys must be disabled; callers use managed identity."
  }

  assert {
    condition     = output.security_posture.key_vault_public_network_access_enabled == false && output.security_posture.key_vault_rbac_enabled
    error_message = "Key Vault must be private and use RBAC."
  }

  assert {
    condition     = output.security_posture.storage_public_network_access_enabled == false && output.security_posture.storage_shared_access_key_enabled == false
    error_message = "Storage must be private with shared keys disabled."
  }

  assert {
    condition     = output.security_posture.key_vault_purge_protection_enabled
    error_message = "Key Vault purge protection is always on."
  }
}

run "prod_tfvars_harden_further" {
  command = plan

  variables {
    environment              = "prod"
    storage_account_name     = "stragapiproddemo"
    storage_replication_type = "ZRS"
    container_registry_name  = "acrragapiproddemo"
    container_registry_sku   = "Premium"
    api_internal_only        = true
    min_replicas             = 1
  }

  assert {
    condition     = output.security_posture.key_vault_purge_protection_enabled
    error_message = "Prod must enable Key Vault purge protection."
  }

  assert {
    condition     = output.security_posture.storage_replication_type == "ZRS"
    error_message = "Prod storage should be zone redundant."
  }

  assert {
    condition     = output.security_posture.openai_local_auth_enabled == false
    error_message = "Prod must also keep API keys disabled."
  }
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment             = "staging"
    storage_account_name    = "stragapidevdemo"
    container_registry_name = "acrragapidevdemo"
  }

  expect_failures = [var.environment]
}
