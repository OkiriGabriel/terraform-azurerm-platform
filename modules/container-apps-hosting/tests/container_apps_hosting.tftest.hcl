# Unit tests for the container-apps-hosting module. Run with: terraform test
# Uses a mocked provider, so no Azure credentials are required.

mock_provider "azurerm" {
  mock_resource "azurerm_container_app_environment" {
    defaults = {
      id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.App/managedEnvironments/app-dev-cae"
    }
  }
  mock_resource "azurerm_user_assigned_identity" {
    defaults = {
      id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ManagedIdentity/userAssignedIdentities/app-dev-cae-acr-pull"
      principal_id = "44444444-4444-4444-4444-444444444444"
    }
  }
}

variables {
  name_prefix                = "app-dev"
  resource_group_name        = "rg"
  location                   = "centralus"
  log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/law"
  apps = {
    api = {
      image       = "mcr.microsoft.com/k8se/quickstart:latest"
      target_port = 80
      health_path = "/"
      env         = { LOG_LEVEL = "info" }
    }
    worker = {
      image        = "mcr.microsoft.com/k8se/quickstart:latest"
      min_replicas = 1
    }
  }
}

run "apps_scale_to_zero_with_ingress" {
  command = plan

  assert {
    condition     = azurerm_container_app.this["api"].template[0].min_replicas == 0
    error_message = "Apps should scale to zero by default."
  }

  assert {
    condition     = length(azurerm_container_app.this["api"].ingress) == 1 && azurerm_container_app.this["api"].ingress[0].target_port == 80
    error_message = "An app with target_port should get ingress."
  }

  assert {
    condition     = length(azurerm_container_app.this["worker"].ingress) == 0
    error_message = "An app without target_port should have no ingress."
  }

  assert {
    condition     = length(azurerm_container_app.this["api"].template[0].container[0].liveness_probe) == 1
    error_message = "health_path should add a liveness probe."
  }

  assert {
    condition     = one(azurerm_container_app_environment.this.workload_profile).workload_profile_type == "Consumption"
    error_message = "The environment should use the Consumption workload profile."
  }

  assert {
    condition     = length(azurerm_user_assigned_identity.acr_pull) == 0
    error_message = "No registry identity should exist when ACR is not enabled."
  }
}

run "private_acr_with_managed_identity" {
  command = plan

  variables {
    acr_enabled      = true
    acr_id           = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg/providers/Microsoft.ContainerRegistry/registries/appdevacr"
    acr_login_server = "appdevacr.azurecr.io"
  }

  assert {
    condition     = azurerm_role_assignment.acr_pull[0].role_definition_name == "AcrPull"
    error_message = "The pull identity should get AcrPull."
  }

  assert {
    condition     = azurerm_container_app.this["api"].registry[0].server == "appdevacr.azurecr.io"
    error_message = "Apps should pull from the private registry."
  }

  assert {
    condition     = azurerm_container_app.this["api"].identity[0].type == "SystemAssigned, UserAssigned"
    error_message = "Apps should carry both a system identity and the pull identity."
  }
}

run "warns_acr_without_ids" {
  command = plan

  variables {
    acr_enabled = true
  }

  expect_failures = [var.acr_id, var.acr_login_server]
}

run "rejects_bad_app_name" {
  command = plan

  variables {
    apps = { Bad_Name = { image = "nginx" } }
  }

  expect_failures = [var.apps]
}
