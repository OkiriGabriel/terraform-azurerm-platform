resource "azurerm_container_app_environment" "this" {
  name                           = "${var.name_prefix}-cae"
  resource_group_name            = var.resource_group_name
  location                       = var.location
  log_analytics_workspace_id     = var.log_analytics_workspace_id
  infrastructure_subnet_id       = var.infrastructure_subnet_id
  internal_load_balancer_enabled = var.infrastructure_subnet_id == null ? null : var.internal_load_balancer_enabled
  zone_redundancy_enabled        = var.infrastructure_subnet_id == null ? null : var.zone_redundancy_enabled
  tags                           = var.tags

  # The Consumption profile scales to zero and bills per second of use.
  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

# ---------------------------------------------------------------------------
# Registry access: a user-assigned identity with AcrPull exists before any app,
# so the first image pull succeeds (no admin passwords).
# ---------------------------------------------------------------------------
resource "azurerm_user_assigned_identity" "acr_pull" {
  count = var.acr_enabled ? 1 : 0

  name                = "${var.name_prefix}-cae-acr-pull"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "acr_pull" {
  count = var.acr_enabled ? 1 : 0

  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.acr_pull[0].principal_id
}

# ---------------------------------------------------------------------------
# Apps
# ---------------------------------------------------------------------------
resource "azurerm_container_app" "this" {
  for_each = var.apps

  name                         = each.key
  resource_group_name          = var.resource_group_name
  container_app_environment_id = azurerm_container_app_environment.this.id
  revision_mode                = each.value.revision_mode
  workload_profile_name        = "Consumption"
  tags                         = var.tags

  identity {
    type         = var.acr_enabled ? "SystemAssigned, UserAssigned" : "SystemAssigned"
    identity_ids = var.acr_enabled ? [azurerm_user_assigned_identity.acr_pull[0].id] : null
  }

  dynamic "registry" {
    for_each = var.acr_enabled ? [1] : []
    content {
      server   = var.acr_login_server
      identity = azurerm_user_assigned_identity.acr_pull[0].id
    }
  }

  dynamic "ingress" {
    for_each = each.value.target_port == null ? [] : [each.value.target_port]
    content {
      target_port      = ingress.value
      external_enabled = each.value.external
      transport        = "auto"

      traffic_weight {
        percentage      = 100
        latest_revision = true
      }
    }
  }

  template {
    min_replicas = each.value.min_replicas
    max_replicas = each.value.max_replicas

    container {
      name    = each.key
      image   = each.value.image
      cpu     = each.value.cpu
      memory  = each.value.memory
      command = each.value.command
      args    = each.value.args

      dynamic "env" {
        for_each = each.value.env
        content {
          name  = env.key
          value = env.value
        }
      }

      dynamic "liveness_probe" {
        for_each = each.value.health_path != null && each.value.target_port != null ? [1] : []
        content {
          transport = "HTTP"
          port      = each.value.target_port
          path      = each.value.health_path
        }
      }

      dynamic "readiness_probe" {
        for_each = each.value.health_path != null && each.value.target_port != null ? [1] : []
        content {
          transport = "HTTP"
          port      = each.value.target_port
          path      = each.value.health_path
        }
      }
    }
  }

  depends_on = [azurerm_role_assignment.acr_pull]
}

check "configuration" {
  assert {
    condition     = var.infrastructure_subnet_id != null || (!var.internal_load_balancer_enabled && !var.zone_redundancy_enabled)
    error_message = "internal_load_balancer_enabled and zone_redundancy_enabled require infrastructure_subnet_id; they are ignored without it."
  }
}
