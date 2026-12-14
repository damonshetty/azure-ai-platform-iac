# azure-ai-platform-iac

A **reference showcase** of how I would deploy a small AI service securely on Azure: a retrieval-augmented generation (RAG) API on Azure Container Apps that calls Azure OpenAI, reads source documents from Blob Storage and uses Key Vault, all over a private network and with managed identity instead of keys.

> **Status: validated in CI, not deployed.** Nothing in this repo has been applied to Azure. Private endpoints and a VNet-integrated Container Apps environment have an hourly cost, and this is kept as infrastructure-as-code that is checked by `terraform validate`, `terraform test` (plan-only with a mocked provider), TFLint and Checkov on every push.

It reuses patterns from my Golf Assist Terraform (Log Analytics daily cap, workspace-based Application Insights, user-assigned identity, RBAC Key Vault, budget alerts, mocked-provider `terraform test`).

## Architecture

```mermaid
flowchart LR
    user([Users / internal apps])

    subgraph vnet["VNet 10.x.0.0/16"]
        subgraph aca_subnet["snet-container-apps /23<br/>(delegated to Microsoft.App/environments)"]
            cae["Container Apps environment<br/>(VNet integrated)"]
            api["RAG API container app<br/>user-assigned managed identity"]
            cae --- api
        end
        subgraph pe_subnet["snet-private-endpoints /24 + NSG"]
            pe_oai(("PE: OpenAI"))
            pe_kv(("PE: Key Vault"))
            pe_blob(("PE: Blob"))
        end
        dns["Private DNS zones<br/>privatelink.openai.azure.com<br/>privatelink.vaultcore.azure.net<br/>privatelink.blob.core.windows.net"]
    end

    oai["Azure OpenAI<br/>public access off, keys off"]
    kv["Key Vault (RBAC)<br/>public access off"]
    st["Storage (blob)<br/>public access off, shared keys off"]
    acr["Azure Container Registry<br/>AcrPull via identity"]
    mon["Log Analytics +<br/>Application Insights"]
    budget["Budget alerts<br/>50/80/100%"]

    user -->|HTTPS| api
    api -->|Entra ID token| pe_oai --> oai
    api --> pe_kv --> kv
    api --> pe_blob --> st
    api -. pulls image .-> acr
    api -. telemetry .-> mon
    dns -. resolves names to PE IPs .- pe_subnet
```

## Network flow

1. A caller reaches the RAG API through Container Apps ingress. In **prod** the environment uses an internal load balancer, so the API is only reachable from inside the VNet (for example through an Application Gateway or private front door added later). In **dev** ingress is external to make demos easy.
2. The API calls Azure OpenAI at `https://oai-<prefix>.openai.azure.com`. The private DNS zone `privatelink.openai.azure.com` is linked to the VNet, so that name resolves to the private endpoint's IP in `snet-private-endpoints` instead of a public address.
3. The same pattern applies to Key Vault (`privatelink.vaultcore.azure.net`) and Blob Storage (`privatelink.blob.core.windows.net`).
4. Public network access is disabled on all three services, so a request from the internet is refused even with a valid token.
5. The NSG on the private endpoint subnet only allows TCP 443 from within the VNet.

## Security choices

| Choice | Why |
| --- | --- |
| **Managed identity over keys** | The container app has a user-assigned managed identity. Azure OpenAI has `local_auth_enabled = false`, and Storage has `shared_access_key_enabled = false`, so there are no API keys or account keys to leak or rotate. |
| **Least-privilege roles** | The identity gets only *Cognitive Services OpenAI User*, *Storage Blob Data Reader*, *Key Vault Secrets User* and *AcrPull*, each scoped to the one resource. |
| **Public network access disabled** | Azure OpenAI, Key Vault and Storage are reachable only through private endpoints. |
| **Private DNS zones** | Service names resolve to private IPs inside the VNet with no application changes. |
| **Key Vault with RBAC and purge protection** | RBAC instead of access policies; purge protection is always on. Terraform creates no secrets, so none end up in state. |
| **Pipeline identity federation** | The Azure DevOps service connections are written for workload identity federation, so pipelines hold no client secrets. |
| **Diagnostics** | Key Vault audit logs, OpenAI logs and blob logs go to Log Analytics; an alert fires on failed API requests. |
| **Budget alerts** | Alerts at 50/80/100% of actual spend and 100% of forecast spend. A budget notifies; it does not stop spend. |

## Repository layout

```
infra/                      Root Terraform module
  environments/dev.tfvars   Dev settings (external ingress, LRS storage, scale to zero)
  environments/prod.tfvars  Prod settings (internal ingress, ZRS storage, min 1 replica)
  modules/network           VNet, subnets, NSGs, private DNS zones and VNet links
  modules/private-endpoint  Reusable private endpoint + DNS zone group
  modules/openai            Azure OpenAI account and chat/embedding deployments
  modules/key-vault         Key Vault (RBAC, private, purge protection)
  modules/storage           Storage account and rag-documents container
  modules/identity          User-assigned identity and role assignments
  modules/container-app     Container Apps environment (VNet integrated), app, ACR
  modules/monitoring        Log Analytics, Application Insights, failure alert
  modules/budget            Resource group budget with alerts
  tests/security.tftest.hcl Plan-only security assertions with a mocked provider
app/                        Small RAG API (FastAPI) with unit tests and Dockerfile
pipelines/                  Azure DevOps YAML pipeline and reusable templates
.github/workflows/ci.yml    GitHub Actions CI that runs the checks
evals/                      Golden set and eval gate script
docs/decisions.md           Architecture decision record
```

## Pipelines

**Azure DevOps** (`pipelines/`, written but not run in Azure DevOps):

- `azure-pipelines.yml`: stages for Validate → Build and test → AI eval gate → Build and push image → Terraform plan → Terraform apply.
- `templates/terraform-validate.yml`: fmt, init without backend, validate, TFLint, Checkov, plan-only tests.
- `templates/build-test.yml`: Python unit tests.
- `templates/docker-build-push.yml`: build and push to ACR with a federated service connection.
- `templates/ai-eval-gate.yml`: runs `evals/run_eval.py`; fails if retrieval, groundedness or refusal scores drop below their thresholds.
- `templates/terraform-plan-apply.yml`: plan, publish the plan file, then a **deployment job** on an Azure DevOps Environment (`ai-platform-dev` / `ai-platform-prod`). Approvals are configured on the Environment, so a person approves the reviewed plan before apply. The apply uses the saved plan file, so what was approved is what runs.
- `drift-check.yml`: weekday schedule, **plan only** with `-detailed-exitcode`. Exit code 2 means drift and fails the run so it gets reviewed; it never applies.

**GitHub Actions** (`.github/workflows/ci.yml`, runs on every push): `terraform fmt`, `init -backend=false`, `validate`, TFLint, Checkov, `terraform test`, API unit tests, the eval gate, a Docker build (no push), YAML parsing and a gitleaks secret scan.

## Running the checks locally

```bash
cd infra
terraform init -backend=false
terraform fmt -check -recursive
terraform validate
terraform test          # plan-only, mocked provider, no Azure login

cd ../app && pip install -r requirements-dev.txt && python -m pytest -q
cd .. && python evals/run_eval.py
```

Please do not run `terraform apply` from this repo without a deliberate decision: it would create billable private endpoints.

## Cost notes

- **Private endpoints** are charged per endpoint-hour plus per GB processed. Four endpoints (OpenAI, Key Vault, blob, and ACR in prod) is the main fixed cost of this design.
- **Private DNS zones** are charged per zone per month, a small amount.
- **Container Apps** consumption billing includes a monthly free grant; dev scales to zero, prod keeps one replica warm.
- **Azure OpenAI** is pay per token (Global Standard deployments with small capacity).
- **Log Analytics** has a 0.2 GB/day cap to stay within the free allowance for a demo.
- **ACR**: Basic in dev; Premium in prod only because private endpoints for ACR need Premium.
- Budgets of £10 (dev) and £50 (prod) send alerts. These figures are placeholders for illustration.

## How this maps to production AI operations

| Production concern | Where it is in this repo |
| --- | --- |
| Secure access to models and data | Private endpoints, private DNS, public access off, managed identity |
| Repeatable environments | Terraform modules with `dev.tfvars` / `prod.tfvars` and separate state keys |
| Controlled releases | Plan → approval → apply of the saved plan; image tagged with the commit SHA |
| Quality of AI output before release | Eval gate on a golden set (retrieval, groundedness, refusal) |
| Configuration drift | Scheduled plan-only drift check |
| Observability | Application Insights, diagnostic settings, failed-request alert |
| Cost control | Budget alerts, Log Analytics cap, scale to zero in dev |
| Supply chain | IaC scanning (Checkov, TFLint) and secret scanning (gitleaks) in CI |

## Next steps (not done)

- Deploy to a non-production subscription if and when that is approved.
- Add image vulnerability scanning and signed images.
- Run the eval gate against the deployed endpoint in Azure mode.
