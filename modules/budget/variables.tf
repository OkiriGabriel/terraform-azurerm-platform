variable "name" {
  description = "Budget name."
  type        = string
}

variable "resource_group_id" {
  description = "ID of the resource group whose spend is tracked."
  type        = string
}

variable "amount" {
  description = "Budget amount per time grain, in the billing currency of the subscription (e.g. 50 = $50/month)."
  type        = number

  validation {
    condition     = var.amount > 0
    error_message = "amount must be greater than 0."
  }
}

variable "time_grain" {
  description = "Budget period: Monthly, Quarterly or Annually."
  type        = string
  default     = "Monthly"

  validation {
    condition     = contains(["Monthly", "Quarterly", "Annually"], var.time_grain)
    error_message = "time_grain must be Monthly, Quarterly or Annually."
  }
}

variable "start_date" {
  description = "First day of the budget, as YYYY-MM-01. null uses the first day of the current month (set once, then left alone)."
  type        = string
  default     = null

  validation {
    condition     = var.start_date == null || can(regex("^[0-9]{4}-[0-9]{2}-01$", coalesce(var.start_date, "x")))
    error_message = "start_date must be the first day of a month in YYYY-MM-01 format."
  }
}

variable "contact_emails" {
  description = "Email addresses notified when a threshold is reached."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for e in var.contact_emails : can(regex("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", e))])
    error_message = "Every contact_emails entry must be a valid email address."
  }
}

variable "action_group_ids" {
  description = "Azure Monitor action groups notified when a threshold is reached (e.g. the alerts module's action group)."
  type        = list(string)
  default     = []
}

variable "actual_thresholds" {
  description = "Percentages of the budget that trigger a notification once actually spent."
  type        = list(number)
  default     = [50, 80, 100]
}

variable "forecast_thresholds" {
  description = "Percentages of the budget that trigger a notification when the forecast predicts they will be exceeded."
  type        = list(number)
  default     = [100]

  validation {
    condition     = length(var.actual_thresholds) + length(var.forecast_thresholds) <= 5 && length(var.actual_thresholds) + length(var.forecast_thresholds) >= 1
    error_message = "Azure allows 1-5 notifications per budget: actual_thresholds plus forecast_thresholds must total 1-5 entries."
  }
}
