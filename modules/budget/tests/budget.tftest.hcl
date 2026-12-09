# Unit tests for the budget module. Run with: terraform test
# Uses a mocked provider, so no Azure credentials are required.

mock_provider "azurerm" {}

variables {
  name              = "app-dev-budget"
  resource_group_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/app-dev-rg"
  amount            = 50
  contact_emails    = ["owner@example.com"]
}

run "default_thresholds" {
  command = plan

  assert {
    condition     = length(azurerm_consumption_budget_resource_group.this.notification) == 4
    error_message = "Defaults should create 3 actual (50/80/100%) and 1 forecast (100%) notifications."
  }

  assert {
    condition     = azurerm_consumption_budget_resource_group.this.time_grain == "Monthly"
    error_message = "Budget should be monthly by default."
  }
}

run "explicit_start_date" {
  command = plan

  variables {
    start_date = "2026-12-01"
  }

  assert {
    condition     = azurerm_consumption_budget_resource_group.this.time_period[0].start_date == "2026-12-01T00:00:00Z"
    error_message = "start_date should be converted to an RFC3339 timestamp."
  }
}

run "action_group_only" {
  command = plan

  variables {
    contact_emails   = []
    action_group_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/app-dev-rg/providers/Microsoft.Insights/actionGroups/ag"]
  }

  assert {
    condition     = length(azurerm_consumption_budget_resource_group.this.notification) == 4
    error_message = "Action groups alone should be enough to create notifications."
  }
}

run "warns_without_recipients" {
  command = plan

  variables {
    contact_emails = []
  }

  expect_failures = [check.recipients]
}

run "rejects_too_many_notifications" {
  command = plan

  variables {
    actual_thresholds   = [25, 50, 75, 90, 100]
    forecast_thresholds = [100]
  }

  expect_failures = [var.forecast_thresholds]
}

run "rejects_mid_month_start" {
  command = plan

  variables {
    start_date = "2026-12-15"
  }

  expect_failures = [var.start_date]
}
