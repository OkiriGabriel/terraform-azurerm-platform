# Budget Module

A monthly (or quarterly/yearly) cost budget on a resource group, with email and action-group notifications.

- **Actual-spend alerts**: by default at 50%, 80% and 100% of the budget.
- **Forecast alerts**: by default when Azure forecasts you will reach 100% before the period ends.
- Notifications go to `contact_emails`, to `action_group_ids` (for example the platform `alerts` action group), or to both.
  A check warns if neither is set.

**Cost:** free. Azure budgets don't charge for the budget or its notifications.

> A budget **does not stop spending**. It only notifies. Cost data in Azure can lag by up to about 24 hours.

## Usage

```hcl
module "budget" {
  source = "./modules/budget"

  name              = "example-dev-budget"
  resource_group_id = azurerm_resource_group.this.id
  amount            = 50 # in the billing currency
  contact_emails    = ["finance@example.com"]

  # Optional
  time_grain          = "Monthly" # Monthly | Quarterly | Annually
  actual_thresholds   = [50, 80, 100]
  forecast_thresholds = [100]
  action_group_ids    = [module.alerts.action_group_id]
}
```

## Inputs

| Name | Description | Type | Default |
|------|-------------|------|---------|
| `name` | Budget name | `string` | required |
| `resource_group_id` | Resource group the budget covers | `string` | required |
| `amount` | Budget amount in the billing currency (> 0) | `number` | required |
| `time_grain` | `Monthly`, `Quarterly` or `Annually` | `string` | `"Monthly"` |
| `start_date` | First day of a month, `YYYY-MM-01`. `null` means the current month | `string` | `null` |
| `contact_emails` | Email recipients | `list(string)` | `[]` |
| `action_group_ids` | Azure Monitor action groups to notify | `list(string)` | `[]` |
| `actual_thresholds` | Percentages of actual spend that send a notification | `list(number)` | `[50, 80, 100]` |
| `forecast_thresholds` | Percentages of forecast spend that send a notification | `list(number)` | `[100]` |

Azure allows 1–5 notifications per budget in total, counting both threshold lists together.

## Outputs

| Name | Description |
|------|-------------|
| `budget_id` | Budget resource ID |
| `amount` | Configured budget amount |

## Notes

- When `start_date` is `null`, it is set from the current month at first apply. Later changes to it are ignored, so the
  budget doesn't show drift every month.
