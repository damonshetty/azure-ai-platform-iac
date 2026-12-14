# Copy to backend.hcl (git-ignored) and fill in. Authenticate with Entra ID, not a storage key:
#   export ARM_USE_AZUREAD=true
#   terraform init -backend-config=backend.hcl
resource_group_name  = "rg-tfstate"
storage_account_name = "<tfstate-storage-account>"
container_name       = "tfstate"
key                  = "azure-ai-platform-<env>.tfstate"
use_azuread_auth     = true
subscription_id      = "<subscription-id>"
