output "environment_id" {
  description = "ID of the Container Apps environment."
  value       = azurerm_container_app_environment.this.id
}

output "environment_default_domain" {
  description = "Default domain of the environment."
  value       = azurerm_container_app_environment.this.default_domain
}

output "app_ids" {
  description = "Map of app names to IDs."
  value       = { for k, v in azurerm_container_app.this : k => v.id }
}

output "app_urls" {
  description = "Map of app names to HTTPS URLs (apps with ingress only)."
  value       = { for k, v in azurerm_container_app.this : k => "https://${v.ingress[0].fqdn}" if length(v.ingress) > 0 }
}

output "app_principal_ids" {
  description = "Map of app names to system-assigned identity principal IDs (grant these access to Key Vault, storage, OpenAI, ...)."
  value       = { for k, v in azurerm_container_app.this : k => v.identity[0].principal_id }
}
