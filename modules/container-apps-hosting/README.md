# Container Apps Hosting Module

Runs your own containers on Azure Container Apps (serverless) and sends their logs to Log Analytics.

- A Container Apps **environment** on the Consumption workload profile, optionally inside your VNet (`infrastructure_subnet_id`)
  with an internal load balancer and zone redundancy.
- A **map of apps**. Each app sets its image, CPU and memory, scale range, ingress, environment variables and health probes.
- Optional **ACR pull**: a user-assigned identity with `AcrPull` on your registry, so no registry passwords are stored.

**Cost:** the Consumption plan has a monthly free grant (180,000 vCPU-seconds, 360,000 GiB-seconds and 2 million requests).
With `min_replicas = 0` (the default), an idle app scales to zero and costs nothing.

> This module is separate from [`container-apps`](../container-apps/README.md), which is the full application stack
> used by `examples/complete`. Use this one when you just need to run containers.

## Usage

```hcl
module "container_apps" {
  source = "./modules/container-apps-hosting"

  name_prefix                = "example-dev"
  resource_group_name        = azurerm_resource_group.this.name
  location                   = "eastus"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id

  apps = {
    api = {
      image       = "mcr.microsoft.com/k8se/quickstart:latest"
      target_port = 80
      health_path = "/"
      env         = { LOG_LEVEL = "info" }
    }
    worker = {
      image        = "myregistry.azurecr.io/worker:1.0.0"
      min_replicas = 1 # no ingress: background worker
    }
  }

  # Pull private images from ACR with a managed identity
  acr_enabled      = true
  acr_id           = module.acr.id
  acr_login_server = module.acr.login_server
}
```

## Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `name_prefix` | Prefix for resource names | `string` | required |
| `resource_group_name` | Resource group | `string` | required |
| `location` | Azure region | `string` | required |
| `tags` | Tags | `map(string)` | `{}` |
| `log_analytics_workspace_id` | Workspace for container logs | `string` | required |
| `infrastructure_subnet_id` | Dedicated subnet (/27 or larger, delegated to `Microsoft.App/environments`) for VNet integration | `string` | `null` |
| `internal_load_balancer_enabled` | Private ingress only (needs a subnet) | `bool` | `false` |
| `zone_redundancy_enabled` | Spread replicas across zones (needs a subnet) | `bool` | `false` |
| `acr_enabled` | Create an identity with AcrPull on `acr_id` | `bool` | `false` |
| `acr_id` / `acr_login_server` | Registry to pull from. Required when `acr_enabled` | `string` | `null` |
| `apps` | Apps to run (see below) | `map(object)` | `{}` |

### `apps` attributes

| Attribute | Default | Notes |
|-----------|---------|-------|
| `image` | required | Full image reference |
| `cpu` / `memory` | `0.25` / `"0.5Gi"` | Must be a supported pair (for example 0.5/1Gi or 1/2Gi) |
| `min_replicas` / `max_replicas` | `0` / `3` | `0` scales to zero when idle |
| `target_port` | `null` | `null` means no ingress (worker) |
| `external` | `true` | Public ingress. Set `false` for environment-internal only |
| `env` | `{}` | Plain environment variables. Put secrets in Key Vault |
| `command` / `args` | `null` | Override the entrypoint |
| `health_path` | `null` | Adds liveness and readiness HTTP probes |
| `revision_mode` | `"Single"` | `Single` or `Multiple` |

## Outputs

| Name | Description |
|------|-------------|
| `environment_id` | Container Apps environment ID |
| `environment_default_domain` | Default domain of the environment |
| `app_ids` | Map of app name to resource ID |
| `app_urls` | Map of app name to HTTPS URL (only apps with ingress) |
| `app_principal_ids` | Map of app name to system-assigned identity principal ID |
