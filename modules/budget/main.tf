locals {
  start_date = var.start_date != null ? "${var.start_date}T00:00:00Z" : formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())

  notifications = concat(
    [for t in var.actual_thresholds : { threshold = t, threshold_type = "Actual" }],
    [for t in var.forecast_thresholds : { threshold = t, threshold_type = "Forecasted" }],
  )
}

resource "azurerm_consumption_budget_resource_group" "this" {
  name              = var.name
  resource_group_id = var.resource_group_id
  amount            = var.amount
  time_grain        = var.time_grain

  time_period {
    start_date = local.start_date
  }

  dynamic "notification" {
    for_each = local.notifications
    content {
      enabled        = true
      operator       = "GreaterThanOrEqualTo"
      threshold      = notification.value.threshold
      threshold_type = notification.value.threshold_type
      contact_emails = var.contact_emails
      contact_groups = var.action_group_ids
    }
  }

  lifecycle {
    # The default start date is derived from timestamp(); keep the first value instead of changing it every plan.
    ignore_changes = [time_period]
  }
}

check "recipients" {
  assert {
    condition     = length(var.contact_emails) > 0 || length(var.action_group_ids) > 0
    error_message = "No contact_emails or action_group_ids are set, so budget notifications will not reach anyone."
  }
}
