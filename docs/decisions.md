# Architecture decisions

Short decision records for the reference design. Status for all: **accepted for the showcase; not deployed**.

## ADR-001: Private endpoints instead of service firewalls

**Context.** The RAG API sends questions and retrieved documents to Azure OpenAI, and reads documents from Storage. These should not be reachable from the public internet.

**Decision.** Disable public network access on Azure OpenAI, Key Vault and Storage, and add a private endpoint for each in a dedicated subnet, with private DNS zones linked to the VNet.

**Consequences.** Traffic stays on the Azure backbone and inside the VNet. There is a per-endpoint hourly cost, and anything outside the VNet (including a laptop or a Microsoft-hosted pipeline agent) cannot reach the data plane. Deployments that need data-plane access, such as uploading documents, would run from a self-hosted agent inside the VNet.

## ADR-002: Managed identity and RBAC instead of keys

**Decision.** Use a user-assigned managed identity on the container app, turn off API keys on Azure OpenAI (`local_auth_enabled = false`) and shared keys on Storage, and grant least-privilege roles scoped to each resource.

**Why user-assigned.** The identity exists before the app, so role assignments can be created first, and the same identity can be reused by jobs such as a document indexing worker.

## ADR-003: VNet-integrated Container Apps environment

**Decision.** Put the Container Apps environment in a subnet delegated to `Microsoft.App/environments`, sized /23 as required for consumption-only environments. Prod uses an internal load balancer; dev keeps external ingress for demos.

## ADR-004: Terraform modules with per-environment tfvars

**Decision.** Small modules per concern, composed by a root module, with `dev.tfvars` and `prod.tfvars`. State is split per environment by state key in an Azure Storage backend that uses Entra ID authentication.

**Alternatives.** Separate folders per environment duplicate code; workspaces are easy to mix up. Separate state keys keep environments isolated while sharing the same code.

## ADR-005: Approval gate between plan and apply

**Decision.** The pipeline publishes the plan file and a readable plan, then runs the apply as a deployment job on an Azure DevOps Environment with an approval check. The apply uses the saved plan, so the approved changes are exactly what is applied.

## ADR-006: Plan-only drift detection

**Decision.** A scheduled pipeline runs `terraform plan -detailed-exitcode` and fails on drift (exit code 2). It never applies, so drift caused by a deliberate manual change is reviewed by a person rather than silently reverted.

## ADR-007: AI eval gate before release

**Decision.** A golden set checks retrieval, groundedness and refusal. The stage fails if any score is below its threshold, which blocks the image build and deployment. The showcase runs it locally in CI; against a deployed service it would call the live endpoint.

## ADR-008: ACR SKU

**Decision.** Basic in dev; Premium in prod, because ACR private endpoints require Premium. Dev accepts a public registry endpoint, with admin user disabled and pulls through `AcrPull`.

## ADR-009: Validation without deployment

**Decision.** Because private endpoints cost money, the repo is checked only with `terraform validate`, plan-only `terraform test` using a mocked provider, TFLint, Checkov and gitleaks. Checkov skips are listed with reasons in `infra/.checkov.yaml`.
