# terraform-azurerm-platform

![Release](https://img.shields.io/github/v/tag/OkiriGabriel/terraform-azurerm-platform?label=release&sort=semver)
![Terraform](https://img.shields.io/badge/Terraform-1.10.0-623CE4?logo=terraform)
![Azure](https://img.shields.io/badge/Azure-Cloud-0078D4?logo=microsoft-azure)
[![Terraform Registry](https://img.shields.io/badge/Terraform%20Registry-OkiriGabriel%2Fplatform%2Fazure-623CE4?logo=terraform)](https://registry.terraform.io/modules/OkiriGabriel/platform/azure)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](./LICENSE)
![Status](https://img.shields.io/badge/Status-Active-success)
![AI/ML](https://img.shields.io/badge/AI%2FML-Azure%20ML%20%7C%20OpenAI%20%7C%20AI%20Search-8A2BE2)
![CI](https://img.shields.io/badge/CI-fmt%20%7C%20validate%20%7C%20test%20%7C%20tfsec%20%7C%20checkov-blue)

Terraform module for an Azure platform. Every capability is opt-in and secure by default:

- a **foundation**: resource group and Log Analytics
- an **AI/ML platform**: Azure Machine Learning, Azure OpenAI and Azure AI Search
- a private **PostgreSQL** database
- **monitoring alerts**

The repository also ships 20+ standalone submodules (networking, Container Apps, Redis, Key Vault, migration and
more) and a complete hub-and-spoke reference deployment.

## 📦 Usage (Terraform Registry)

Published at [registry.terraform.io/modules/OkiriGabriel/platform/azure](https://registry.terraform.io/modules/OkiriGabriel/platform/azure).

```hcl
provider "azurerm" {
  features {}
}

module "platform" {
  source  = "OkiriGabriel/platform/azure"
  version = "~> 3.1"

  name_prefix = "app-dev"
  location    = "centralus"

  # Everything below is optional and off by default.
  network = {
    private_endpoint_subnet_id = azurerm_subnet.private_endpoints.id
    private_dns_vnet_ids       = { main = azurerm_virtual_network.main.id }
  }

  postgresql = { enabled = true }

  alerts = {
    enabled         = true
    email_receivers = { devops = "devops@example.com" }
  }

  ai_ml = {
    enabled                   = true
    private_endpoints_enabled = true
    openai_location           = "eastus2"
    openai_deployments = {
      gpt-4o-mini = { model_name = "gpt-4o-mini", model_version = "2024-07-18", sku_name = "GlobalStandard" }
    }

    # Azure AI Foundry: projects plus a single endpoint for OpenAI and catalog models
    ai_foundry_enabled = true
  }

  # Monthly cost budget with email alerts (free)
  budget = {
    enabled        = true
    amount         = 100
    contact_emails = ["finance@example.com"]
  }

  # Serverless containers that scale to zero (Consumption free grant)
  container_apps = {
    enabled = true
    apps = {
      api = { image = "mcr.microsoft.com/k8se/quickstart:latest", target_port = 80 }
    }
  }
}
```

### Root module inputs

| Name | Description | Default |
|------|-------------|---------|
| `name_prefix` | Prefix for all names (2-14 lowercase chars) | **required** |
| `location` | Azure region | **required** |
| `name_suffix` | Suffix for globally unique names; `null` generates a random 4-char suffix | `null` |
| `tags` | Tags for every resource | `{}` |
| `create_resource_group` / `resource_group_name` | Create a resource group, or deploy into an existing one | `true` / `"<prefix>-rg"` |
| `log_analytics` | `{ sku, retention_days }` | `PerGB2018`, 30 days |
| `network` | `{ private_endpoint_subnet_id, private_dns_vnet_ids }` for private endpoints | `{}` |
| `ai_ml` | Azure ML, OpenAI, AI Search and AI Foundry ([options](./modules/ai-ml/README.md)) | disabled |
| `postgresql` | PostgreSQL Flexible Server ([options](./modules/postgresql/README.md)) | disabled |
| `alerts` | Email alerts, plus automatic alerts for enabled features ([options](./modules/alerts/README.md)) | disabled |
| `budget` | Cost budget on the resource group with actual and forecast alerts ([options](./modules/budget/README.md)) | disabled |
| `container_apps` | Serverless Container Apps environment and apps ([options](./modules/container-apps-hosting/README.md)) | disabled |

### Root module outputs

| Name | Description |
|------|-------------|
| `resource_group_name`, `resource_group_id` | Resource group |
| `log_analytics_workspace_id` | Log Analytics workspace |
| `name_suffix` | Suffix used in global names |
| `ai_ml` | `{ workspace_name, workspace_id, openai_endpoint, openai_account_id, search_endpoint, foundry_endpoint, foundry_projects }` or `null` |
| `postgresql` | `{ server_id, fqdn, administrator_login, administrator_password_secret_id, database_names }` or `null` |
| `postgresql_administrator_password` | Generated password (sensitive) |
| `alerts_action_group_id` | Action group for your own alert rules |
| `container_apps` | `{ environment_id, app_urls, principal_ids }` or `null` |
| `budget_id` | Budget ID, or `null` |

### Submodules

Each folder in [`modules/`](./modules) can be used on its own:

```hcl
module "redis" {
  source  = "OkiriGabriel/platform/azure//modules/redis"
  version = "~> 3.1"
  # ...
}
```

### Examples

- [`examples/basic`](./examples/basic): private PostgreSQL plus email alerts in a new VNet (about $15–20/month)
- [`examples/complete`](./examples/complete): the full hub-and-spoke platform with dev/prod workspaces

## 📋 Table of Contents

- [Usage (Terraform Registry)](#-usage-terraform-registry)
- [Architecture Overview](#architecture-overview)
- [Features](#features)
- [AI / ML Platform](#-ai--ml-platform)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#-project-structure)
- [Module Documentation](#module-documentation)
- [Standards & Conventions](#-standards--conventions)
- [CI/CD Pipeline](#cicd-pipeline)
- [Contributing](#contributing)
- [Security](#security)
- [Maintenance](#maintenance)
- [Support](#support)

## 🏗️ Architecture Overview

### Network Topology
- **Hub-Spoke Architecture**: Central hub VNet with multiple spoke VNets for workload isolation
- **Azure Virtual WAN**: Global transit network architecture (Azure's transit gateway)
- **VNet Peering**: Regional and global peering for multi-region connectivity
- **Advanced Routing**: Custom route tables, UDRs, Route Servers, and BGP support

### Core Infrastructure
- **Azure Kubernetes Service (AKS)**: Production-ready container orchestration
- **Security Infrastructure**: Azure Firewall, NSGs, DDoS protection, Security Center
- **Networking**: Hub-spoke topology, VNet peering, Virtual WAN
- **Container Apps**: Serverless container hosting
- **Redis Cache**: Distributed caching
- **Azure Container Registry**: Private container image registry
- **Key Vault**: Secret and certificate management
- **Storage**: Blob storage with CDN integration
- **Notification Hub**: Push notifications
- **Monitoring**: Log Analytics, Application Insights
- **PostgreSQL Flexible Server**: Private, Key Vault-backed managed database (optional)
- **Alerting**: Email/webhook alerts for Redis, Key Vault, Container Apps, PostgreSQL, OpenAI and Azure Service Health (optional)

### AI / ML Infrastructure
- **Azure Machine Learning**: Workspace, model registry, pipelines and managed endpoints
- **Compute Clusters**: CPU/GPU training clusters (e.g. NVIDIA T4) that scale to zero when idle
- **Azure OpenAI**: GPT-4o / GPT-4o-mini and embedding model deployments
- **Azure AI Search**: Vector and hybrid search for Retrieval-Augmented Generation (RAG)
- **Key-less Security**: Managed identities and Entra ID role assignments between services, no API keys

### Migration Capabilities
- **Azure Migrate**: On-premises discovery and assessment
- **Database Migration Service**: SQL, PostgreSQL, MySQL migrations
- **Azure Site Recovery**: VM disaster recovery and migration
- **Automation**: Pre/post migration runbooks

## ✨ Features

### Networking
-  Hub-and-spoke network topology
-  Azure Virtual WAN for global transit
-  Regional and global VNet peering
-  Azure Firewall with threat intelligence
-  Network Security Groups with custom rules
-  Route Server for dynamic BGP routing
-  Traffic Manager for global load balancing
-  Azure Front Door for HTTP(S) routing

### Security
-  Azure Firewall with application and network rules
-  DDoS Protection Standard (optional)
-  Azure Security Center (Defender for Cloud)
-  Azure Bastion for secure VM access
-  Private endpoints for PaaS services
-  Key Vault integration
-  Managed identities
-  Automated security scanning (TFSec, Checkov)

### Container & Compute
-  Azure Kubernetes Service (AKS)
-  Container Apps for serverless workloads
-  Auto-scaling node pools
-  Azure CNI networking
-  Azure AD RBAC integration
-  Container Insights monitoring

### AI / ML
-  Azure Machine Learning workspace with dedicated Key Vault, storage and App Insights
-  GPU and CPU compute clusters with scale-to-zero and low-priority VMs
-  Azure OpenAI model deployments (Standard / GlobalStandard SKUs)
-  Azure AI Search for vector search / RAG
-  Azure AI Foundry resource and projects (opt-in)
-  Entra ID-only auth (local/API-key auth disabled by default)
-  Optional private endpoints and private DNS integration
-  Diagnostic logs to Log Analytics
-  Per-environment feature flag (`ai_ml_config.enabled`)
-  Unit tests with mocked providers (`terraform test`)

### Migration & DR
-  Azure Migrate for assessment
-  Database Migration Service
-  Azure Site Recovery
-  Backup and recovery policies
-  Replication health monitoring

### Database
-  PostgreSQL Flexible Server (versions 13-17), Burstable to Memory Optimized SKUs
-  Private endpoint + private DNS zone linked to hub and spoke VNets
-  Generated admin password stored in Key Vault; Entra ID authentication
-  Optional zone-redundant HA, geo-redundant backups, 7-35 day retention
-  Databases and server parameters as code
-  Per-environment feature flag (`database_config.enabled`)

### Alerting
-  Action group with email and Teams/Slack webhook receivers
-  Metric alerts built automatically from deployed services (Redis, Key Vault, Container Apps, PostgreSQL, OpenAI)
-  Azure Service Health alerts (outages, maintenance, security advisories)
-  Per-environment feature flag (`alert_config.enabled`), about $0.10 per alert rule per month

### Automation & Monitoring
-  GitHub Actions CI/CD pipeline
-  Automated Terraform validation
-  Security scanning on every PR
-  Log Analytics workspace
-  Diagnostic settings
-  Pre-migration assessment runbooks

## 🤖 AI / ML Platform

The [`ai-ml`](./modules/ai-ml/README.md) module adds an AI platform on top of the existing hub-and-spoke foundation.
It reuses the shared Log Analytics workspace and Container Registry.

```text
                 ┌────────────────────────┐   managed identity   ┌──────────────────────┐
  az ml / SDK ──▶│  Azure ML Workspace    │─────────────────────▶│     Azure OpenAI     │
                 │  + compute clusters    │                      │ gpt-4o / embeddings  │
                 └──┬──────┬──────┬───────┘                      └──────────▲───────────┘
                    │      │      │                                         │ MI
                    ▼      ▼      ▼                              ┌──────────┴───────────┐
               Storage  Key Vault  App Insights ──▶ Log Analytics│   Azure AI Search    │
                                                                 │  (vector index, RAG) │
               ACR (shared, environment images)                  └──────────────────────┘
```

### Enable it

The platform is **disabled by default** so it adds no cost until you opt in. Turn it on per environment:

```hcl
# examples/complete/vars_enviro_dev.tf
ai_ml_config = {
  enabled         = true
  openai_location = "eastus2"   # region with your model quota
  compute_clusters = {
    cpu-dev = { vm_size = "Standard_DS3_v2", max_nodes = 2 }
  }
  openai_deployments = {
    gpt-4o-mini = { model_name = "gpt-4o-mini", model_version = "2024-07-18", sku_name = "GlobalStandard" }
  }
  # ...see examples/complete/vars_enviro_dev.tf for every option
}
```

```bash
./automation/register_providers.sh     # registers MachineLearningServices, CognitiveServices, Search
terraform plan -out=tfplan && terraform apply tfplan
terraform output ai_ml_openai_endpoint
```

| | Dev default | Prod default |
|---|---|---|
| Network | Public | Private (set `private_endpoint_subnet_id`) |
| Compute | `cpu-dev` (low priority) | `cpu-train` + `gpu-t4` (dedicated) |
| Models | gpt-4o-mini, text-embedding-3-small | gpt-4o, text-embedding-3-large |
| AI Search | basic, 1 replica | standard, 3 replicas |
| Storage | LRS | ZRS |

📘 **Full guide:** [docs/AI_ML_SETUP.md](./docs/AI_ML_SETUP.md). It covers:

- prerequisites and quota
- data-plane RBAC
- calling OpenAI with Entra ID
- submitting training jobs
- RAG setup
- production hardening, costs and troubleshooting

## 🗄️ Database & Alerting

Both features are **off by default**. Enable them per environment in `examples/complete/vars_enviro_dev.tf` / `examples/complete/var_enviro_prod.tf`.

**PostgreSQL**: set `database_config.enabled = true`. Dev uses the cheapest Burstable server (about $15/month).
Prod uses General Purpose with zone-redundant high availability. The server is reachable only through a private
endpoint in the spoke. The admin password is generated and stored in the platform Key Vault.
See [modules/postgresql](./modules/postgresql/README.md).

```bash
terraform output postgresql_fqdn
az keyvault secret show --vault-name example-dev-kvt --name example-dev-psql-admin-password --query value -o tsv
```

**Alerts**: add your email and set `alert_config.enabled = true`:

```hcl
alert_config = {
  enabled                  = true
  email_receivers          = { devops = "you@yourdomain.com" }
  service_health_enabled   = true
  service_health_locations = []
}
```

The alert set is built from what's deployed. Database and OpenAI alerts appear only when those features are on.
See [modules/alerts](./modules/alerts/README.md) for the full list.

## 📦 Prerequisites

### Required Tools
- **Terraform** >= 1.10.0 ([Download](https://www.terraform.io/downloads))
- **Azure CLI** >= 2.50.0 ([Install](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli))
- **Git** >= 2.30
- **Azure Subscription** with appropriate permissions

### Optional Tools
- **TFLint** - Terraform linter ([Install](https://github.com/terraform-linters/tflint))
- **TFSec** - Security scanner ([Install](https://github.com/aquasecurity/tfsec))
- **Checkov** - Policy-as-code scanner ([Install](https://www.checkov.io/))
- **Pre-commit** - Git hooks ([Install](https://pre-commit.com/))

### Azure Permissions
Ensure you have:
- Contributor role on the subscription
- User Access Administrator (for RBAC assignments)
- Or Owner role (recommended)

## 🚀 Quick Start

These steps deploy the complete hub-and-spoke reference platform from [`examples/complete`](./examples/complete).
To use the module from your own code instead, see [Usage](#-usage-terraform-registry).

### 1. Clone the Repository
```bash
git clone https://github.com/OkiriGabriel/terraform-azurerm-platform.git
cd terraform-azurerm-platform/examples/complete
```

Without the Registry, you can pin a submodule to a release tag with a Git source:

```hcl
module "ai_ml" {
  source = "git::https://github.com/OkiriGabriel/terraform-azurerm-platform.git//modules/ai-ml?ref=v3.1.0"
}
```

### 2. Configure Azure Authentication
```bash
# Login to Azure
az login

# Set subscription
az account set --subscription "your-subscription-id"

# Verify
az account show
```

### 3. Configure Terraform Cloud (Optional)
If using Terraform Cloud:
```bash
# Login to Terraform Cloud
terraform login

# The configuration is already set in examples/complete/provider.tf
```

### 4. Register Resource Providers
```bash
../../automation/register_providers.sh
```

### 5. Initialize Terraform
```bash
terraform init
```

### 6. Select or Create Workspace
```bash
# List available workspaces
terraform workspace list

# Select existing workspace
terraform workspace select example-infrastructure-dev

# Or create new workspace
terraform workspace new example-infrastructure-dev
```

### 7. Review Configuration
Edit environment-specific configuration:
- For dev: `examples/complete/vars_enviro_dev.tf`
- For prod: `examples/complete/var_enviro_prod.tf`

See `examples/complete/vars_module_examples.tf` for configuration examples. To enable the AI/ML platform, set
`ai_ml_config.enabled = true` (see [AI / ML Platform](#-ai--ml-platform)).

### 8. Plan Infrastructure
```bash
terraform plan -out=tfplan
```

### 9. Apply Changes
```bash
terraform apply tfplan
```

### 10. Verify Deployment
```bash
# Check resources in Azure Portal or CLI
az resource list --resource-group example-dev-resource-group --output table
```

## 🗂️ Project Structure

```text
.
├── main.tf, variables.tf,    # Root module (published to the Terraform Registry)
│   outputs.tf, versions.tf
├── tests/                    # Root module tests (mocked providers)
├── examples/
│   ├── basic/                # Minimal: PostgreSQL + alerts in a new VNet
│   └── complete/             # Full hub-and-spoke deployment (dev/prod workspaces)
│       ├── provider.tf       # Provider + backend
│       ├── vars_enviro_*.tf  # Per-environment configuration
│       ├── ai_ml.tf, database.tf, alerts.tf, acr.tf, ...
│       └── tests/            # Plan smoke test
├── modules/
│   └── <module>/
│       ├── main.tf           # Resources
│       ├── variables.tf      # Inputs (with descriptions & validation)
│       ├── outputs.tf        # Outputs
│       ├── versions.tf       # Terraform + provider constraints
│       ├── README.md         # Module documentation
│       └── tests/            # Optional `terraform test` suites
├── docs/
│   └── AI_ML_SETUP.md        # AI/ML setup guide
├── automation/               # Helper scripts (provider registration, imports)
└── .github/workflows/        # CI pipelines
```

## 📚 Module Documentation

### Core Modules

| Module | Description | Documentation |
|--------|-------------|---------------|
| **aks** | Azure Kubernetes Service | [README](./modules/aks/README.md) |
| **security** | Security infrastructure | [README](./modules/security/README.md) |
| **vnet-peering** | VNet peering management | [README](./modules/vnet-peering/README.md) |
| **virtual-wan** | Azure Virtual WAN | [README](./modules/virtual-wan/README.md) |
| **routing** | Advanced routing | [README](./modules/routing/README.md) |
| **azure-migrate** | Migration assessment | [README](./modules/azure-migrate/README.md) |
| **database-migration** | Database migration | [README](./modules/database-migration/README.md) |
| **site-recovery** | VM DR and migration | [README](./modules/site-recovery/README.md) |
| **hub** | Hub network | [README](./modules/hub/README.md) |
| **spoke** | Spoke network | [README](./modules/spoke/README.md) |
| **container-apps** | Container Apps | [README](./modules/container-apps/README.md) |
| **acr** | Container Registry | [README](./modules/acr/README.md) |
| **keyvault** | Key Vault | [README](./modules/keyvault/README.md) |
| **redis** | Redis Cache | [README](./modules/redis/README.md) |
| **ai-ml** | Azure ML, OpenAI, AI Search | [README](./modules/ai-ml/README.md) |
| **postgresql** 🆕 | PostgreSQL Flexible Server | [README](./modules/postgresql/README.md) |
| **alerts** 🆕 | Action group, metric & Service Health alerts | [README](./modules/alerts/README.md) |
| **blob-storage** | Blob storage + CDN | [README](./modules/blob-storage/README.md) |
| **monitoring** | Prometheus, Grafana, Loki | [README](./modules/monitoring/README.md) |
| **notification-hub** | Push notifications | [README](./modules/notification-hub/README.md) |
| **resource_group** | Resource group | [README](./modules/resource_group/README.md) |

For detailed module documentation, see [MODULES_README.md](./MODULES_README.md)

## 📐 Standards & Conventions

Every module follows the same layout and rules, and CI enforces them:

| Standard | Rule |
|----------|------|
| **File layout** | `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf`, `README.md`. No outputs inside `main.tf` |
| **Version pinning** | Each module declares `required_version >= 1.10.0` and `azurerm ~> 4.81` in `versions.tf`, so it validates on its own. Code must be free of provider deprecation warnings |
| **Formatting** | `terraform fmt -recursive` (CI fails on unformatted code) |
| **Naming** | `<prefix>-<env>-<service>` (e.g. `example-dev-mlw`). Storage and ACR names are alphanumeric only (`exampledevmlsa`) |
| **Inputs** | Every variable has a `description` and `type`. Constrained values get a `validation` block |
| **Outputs** | Every output has a `description`. Secrets are marked `sensitive = true` |
| **Tagging** | All resources take `tags`: `Environment`, `Project`, `Owner`, `CostCenter`, `BusinessUnit`, `ManagedBy`, plus a `Workload` tag where useful |
| **Feature flags** | Optional or costly capabilities are switched with `<feature>_config.enabled` and default to off |
| **Security** | Managed identities over keys, TLS 1.2+, diagnostic settings to Log Analytics, private endpoints in prod |
| **Testing** | New modules ship `tests/*.tftest.hcl` with mocked providers |
| **Documentation** | Every module has a README (CI fails without one) |

## 🔄 CI/CD Pipeline

### Automated Checks

Every pull request automatically runs:

1. **Terraform Validation**
   - Format checking (`terraform fmt`). **Fails the build** if code is unformatted
   - Initialization (`terraform init`)
   - Validation (`terraform validate`) for the dev and prod workspaces
   - **Plan smoke test** (`terraform test` at the root): plans the whole configuration with mocked providers, catching
     wiring errors and invalid names before `apply`

2. **Security Scanning**
   - **TFSec**: Terraform security scanner
   - **Checkov**: Policy-as-code validation
   - **TruffleHog**: Secret detection
   - **Sensitive file checks**

3. **Quality Checks**
   - **TFLint**: Terraform linting
   - **Module testing**: Every module is discovered automatically. For each one, CI runs
     `fmt`, `init`, `validate` and `terraform test` (mocked providers, no Azure credentials needed)
   - **Documentation checks**: The root docs and a README in every module are required

4. **PR Checks**
   - PR title format validation
   - PR size recommendations
   - Breaking changes detection
   - Label requirements

### GitHub Actions Workflows

- `.github/workflows/terraform-validate.yml` - Main validation pipeline
- `.github/workflows/pr-checks.yml` - PR-specific checks

### Running the checks locally

```bash
terraform fmt -recursive
terraform init -backend=false && terraform validate && terraform test      # root module
for m in modules/*/; do (cd "$m" && terraform init -backend=false -input=false >/dev/null && terraform validate); done
for m in ai-ml postgresql alerts; do (cd modules/$m && terraform test); done
(cd examples/complete && terraform init -backend=false && terraform validate && terraform test)
(cd examples/basic && terraform init -backend=false && terraform validate)
tflint --recursive
tfsec . --config-file .tfsec.yml
```

### PR title format

PR titles must follow [Conventional Commits](https://www.conventionalcommits.org/). Otherwise the
*PR Title Check* fails with `No release type found in pull request title`. Examples:

```text
feat: add AI/ML platform module
fix(spoke): correct NSG association
docs: update AI/ML setup guide
ci: run terraform test for all modules
```

### Required Secrets

Add these secrets to your GitHub repository:

| Secret | Description |
|--------|-------------|
| `TF_API_TOKEN` | Terraform Cloud API token (if using TF Cloud) |
| `GITHUB_TOKEN` | Automatically provided by GitHub |

### Status Badges

The CI/CD pipeline provides real-time status for:
- Terraform validation status
- Security scan results
- Test coverage
- Documentation completeness

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guide](./CONTRIBUTING.md) for details.

### Quick Contribution Steps

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes
4. Run tests locally:
   ```bash
   terraform fmt -recursive
   terraform validate
   tfsec .
   tflint --recursive
   ```
5. Commit your changes (follow [conventional commits](https://www.conventionalcommits.org/))
6. Push to your fork
7. Open a Pull Request

### Commit Message Format
```
<type>(<scope>): <subject>

Examples:
feat(aks): add support for multiple node pools
fix(security): correct firewall rule priority
docs(readme): update installation instructions
```

### Code Review Process
1. Automated checks must pass
2. At least one maintainer approval required
3. No unresolved conversations
4. Up-to-date with main branch

## 🔒 Security

### Reporting Security Issues

**DO NOT** create public issues for security vulnerabilities.

Email: security@yourcompany.com

Include:
- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (optional)

### Security Features

- 🔐 No secrets in code (verified by TruffleHog)
- 🛡️ TFSec security scanning on every PR
-  Checkov policy validation
- 🔍 Automated sensitive file detection
- 📊 Security Center (Defender for Cloud) integration
- 🔑 Key Vault for secret management
- 🌐 Private endpoints for PaaS services
- 🚪 Azure Bastion for secure VM access

### Best Practices

1. Never commit `.tfvars` files with secrets
2. Use Key Vault for all secrets
3. Enable Azure AD authentication where possible
4. Implement least-privilege access
5. Enable diagnostic logs
6. Use private endpoints
7. Review security scan results

## 🔧 Maintenance

### Regular Tasks

1. **Update Dependencies**
   ```bash
   # Update provider versions in provider.tf
   # Test in dev environment first
   terraform init -upgrade
   ```

2. **Review Security Scans**
   ```bash
   tfsec . --config-file .tfsec.yml
   checkov -d . --framework terraform
   ```

3. **Update Documentation**
   - Keep README files current
   - Update examples
   - Document breaking changes

### Provider upgrades (azurerm)

The configuration targets **azurerm `~> 4.81`** and produces no deprecation warnings. That is a prerequisite for
moving to azurerm v5. A dry run against v5 leaves only two changes that can't be made on 4.x, because the
v5 syntax doesn't exist there:

| File | v4 syntax (current) | v5 syntax |
|------|---------------------|-----------|
| `modules/acr/main.tf` | `georeplications { regional_endpoint_enabled = ... }` (optional) | `global_endpoint_routing_enabled` (required) |
| `modules/spoke/main.tf` | `service_endpoints = ["Microsoft.KeyVault"]` | `service_endpoint { service = "Microsoft.KeyVault" }` |

To upgrade:

1. Make these two edits.
2. Change `~> 4.81` to `~> 5.0` in `provider.tf` and every `modules/*/versions.tf`.
3. Run `terraform init -upgrade`, then `terraform plan`, and review the plan before applying.

### Troubleshooting

Common issues and solutions:

1. **Terraform Init Fails**
   - Check Terraform Cloud authentication
   - Verify workspace exists
   - Check internet connectivity

2. **Validation Errors**
   - Run `terraform fmt -recursive`
   - Check variable definitions
   - Verify provider versions

3. **Security Scan Failures**
   - Review TFSec output
   - Fix issues or add exceptions in `.tfsec.yml`
   - Document reasons for exceptions

4. **Module Not Found**
   - Ensure module path is correct
   - Run `terraform init`
   - Check module source

## 📊 Environment Configuration

### Development Environment
File: `examples/complete/vars_enviro_dev.tf`
- Lower-cost SKUs
- Single-instance deployments
- Basic monitoring
- Non-production workloads

### Production Environment
File: `examples/complete/var_enviro_prod.tf`
- Production-grade SKUs
- High availability
- Advanced monitoring
- Multi-region support

### Configuration Examples
See `examples/complete/vars_module_examples.tf` for detailed configuration examples.

## 📈 Monitoring and Observability

- **Log Analytics**: Centralized logging
- **Application Insights**: Application monitoring
- **Diagnostic Settings**: Enabled for all resources
- **Container Insights**: AKS monitoring
- **Azure Monitor**: Metrics and alerts

## 💰 Cost Management

All resources are tagged for cost tracking:
- `Environment`: dev/prod
- `Project`: example
- `Owner`: Team name
- `CostCenter`: Cost center code
- `BusinessUnit`: Business unit
- `ManagedBy`: Terraform
- `Workload`: e.g. `ai-ml` (lets you filter AI spend in Cost Management)

> AI/ML cost drivers are GPU node-minutes, OpenAI tokens and the always-on AI Search SKU. Clusters
> scale to zero by default. See the [cost overview](./docs/AI_ML_SETUP.md#6-cost-overview-approximate).

Set a **budget** with `budget = { enabled = true, amount = 100, contact_emails = [...] }`. It sends email when actual
spend reaches 50/80/100% of the amount, or when Azure forecasts you will pass 100%. Budgets are free.

Review costs in Azure Cost Management + Billing.

## 📖 Additional Documentation

- [AI / ML Setup Guide](./docs/AI_ML_SETUP.md) - Enable and use Azure ML, OpenAI and AI Search
- [AI / ML Module](./modules/ai-ml/README.md) - Module inputs, outputs and role assignments
- [PostgreSQL Module](./modules/postgresql/README.md) - Database configuration and connecting
- [Alerts Module](./modules/alerts/README.md) - Alert rules and notification setup
- [Modules Documentation](./MODULES_README.md) - Detailed module documentation
- [Implementation Summary](./IMPLEMENTATION_SUMMARY.md) - Implementation details
- [Contributing Guide](./CONTRIBUTING.md) - How to contribute
- [Configuration Examples](./examples/complete/vars_module_examples.tf) - Example configurations

## 🆘 Support

### Getting Help

- **Issues**: [GitHub Issues](https://github.com/OkiriGabriel/terraform-azurerm-platform/issues)
- **Discussions**: [GitHub Discussions](https://github.com/OkiriGabriel/terraform-azurerm-platform/discussions)
- **Email**: thedavidoyebanji@gmail.com

### Resources

- [Azure Documentation](https://docs.microsoft.com/en-us/azure/)
- [Terraform Documentation](https://www.terraform.io/docs)
- [AzureRM Provider](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure Machine Learning](https://learn.microsoft.com/azure/machine-learning/)
- [Azure OpenAI](https://learn.microsoft.com/azure/ai-services/openai/)
- [Azure AI Search](https://learn.microsoft.com/azure/search/)

## 📜 License

Released under the [MIT License](./LICENSE).

## 👥 Team

Maintained by the DevOps Team

## 🙏 Acknowledgments

- Microsoft Azure team for excellent documentation
- HashiCorp for Terraform
- Open source security tools (TFSec, Checkov, TruffleHog)
- All contributors to this project

---

**Last Updated**: November 2026  
**Version**: [v3.1.0](https://github.com/OkiriGabriel/terraform-azurerm-platform/releases/tag/v3.1.0)  
**Status**: Production Ready