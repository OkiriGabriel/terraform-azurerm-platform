output "budget_id" {
  description = "ID of the consumption budget."
  value       = azurerm_consumption_budget_resource_group.this.id
}

output "amount" {
  description = "Budget amount per time grain."
  value       = azurerm_consumption_budget_resource_group.this.amount
}
