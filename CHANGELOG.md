# Changelog

All notable changes to this project are documented here. Versions follow [Semantic Versioning](https://semver.org/).

## [3.1.0]

### Added
- **Azure AI Foundry** (`ai_ml.ai_foundry_enabled`): an `AIServices` resource with Foundry projects (each with a managed
  identity and Search read access), model deployments, diagnostics and an optional private endpoint.
  New root outputs: `ai_ml.foundry_endpoint` and `ai_ml.foundry_projects`.
- **Budgets** (`budget`, new `modules/budget`): a resource-group cost budget with actual (50/80/100%) and forecast (100%)
  email alerts. Notifications also go to the alerts action group when `alerts` is enabled. Free.
- **Container Apps hosting** (`container_apps`, new `modules/container-apps-hosting`): a serverless environment plus a
  map of apps. Apps scale to zero, and support ingress, health probes, VNet integration and password-less ACR pull.
  With `alerts` enabled, each app also gets an automatic restart alert.
- **Dependabot**: weekly grouped update PRs for Terraform providers and GitHub Actions.
- CI tests against both the minimum supported Terraform (1.10.0) and the latest release.

### Fixed
- Storage accounts in the `azure-migrate`, `blob-storage`, `container-apps`, `database-migration`, `monitoring` and
  `site-recovery` modules now set TLS 1.2 minimum, block public nested items, and use a SAS expiration policy (Checkov).
  `blob-storage` keeps its per-account TLS and public-access inputs and only gains the SAS policy.
- `examples/complete`: the dev and prod frontend storage account names no longer collide.

All new features are off by default. No breaking changes.

## [3.0.1]

### Fixed
- The docs now use the real Registry address `OkiriGabriel/platform/azure`. The README and examples said `.../azurerm`,
  which returns "module not found".

### Added
- MIT license (`LICENSE`) and a Terraform Registry badge.

### Removed
- Version 2.1.0 from the Registry and GitHub Releases. Its root was a deployment, not a reusable module.

## [3.0.0] - Terraform Registry release

### Breaking changes
- **The repository root is now a reusable module**, published as `OkiriGabriel/platform/azure`.
  The hub-and-spoke deployment that used to live at the root moved to `examples/complete/`. Run Terraform from
  that folder, and move any local state there first.
- The repository was renamed from `terraform-azure-platform` to `terraform-azurerm-platform` (GitHub redirects the old URL).
- `modules/ai-ml`: private endpoints now need `private_endpoints_enabled = true` as well as `private_endpoint_subnet_id`.
  An explicit flag works even when the subnet is created in the same apply.

### Added
- Root platform module:
  - always creates a resource group (or uses an existing one) and a Log Analytics workspace
  - opt-in `ai_ml`, `postgresql` and `alerts` features
  - adds a random suffix so global names stay unique
- `examples/basic`: a private PostgreSQL database with email alerts in a new VNet.
- Root module test suite, plus CI validation of both examples.
- `modules/postgresql`: private Flexible Server with a Key Vault-stored password, Entra auth, and optional HA and geo-backup.
- `modules/alerts`: action group, metric alerts and a Service Health alert.

### Changed
- azurerm provider `~> 4.81` with zero deprecation warnings. Key Vaults set `rbac_authorization_enabled`
  explicitly, which azurerm v5 requires.

### Fixed
- Two storage account names were over Azure's 24-character limit.

## [2.1.0]
- AI/ML module (Azure ML, OpenAI, AI Search), standardized module layout, CI module tests,
  free-by-default security settings.
