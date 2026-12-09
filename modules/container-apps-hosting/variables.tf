variable "name_prefix" {
  description = "Prefix for resource names (e.g. \"app-dev\")."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for the environment and apps."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
  default     = {}
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace that receives container logs."
  type        = string
}

# ---------------------------------------------------------------------------
# Environment
# ---------------------------------------------------------------------------
variable "infrastructure_subnet_id" {
  description = "Optional dedicated subnet (/27 or larger, delegated to Microsoft.App/environments) for VNet integration. null uses Azure-managed networking."
  type        = string
  default     = null
}

variable "internal_load_balancer_enabled" {
  description = "Expose apps only inside the VNet (requires infrastructure_subnet_id)."
  type        = bool
  default     = false
}

variable "zone_redundancy_enabled" {
  description = "Spread replicas across availability zones (requires infrastructure_subnet_id)."
  type        = bool
  default     = false
}

# ---------------------------------------------------------------------------
# Registry
# ---------------------------------------------------------------------------
variable "acr_enabled" {
  description = "Pull images from a private Azure Container Registry with a managed identity (no passwords)."
  type        = bool
  default     = false
}

variable "acr_id" {
  description = "ID of the Azure Container Registry (required when acr_enabled is true)."
  type        = string
  default     = null

  validation {
    condition     = !var.acr_enabled || var.acr_id != null
    error_message = "acr_id is required when acr_enabled is true."
  }
}

variable "acr_login_server" {
  description = "Login server of the registry, e.g. myregistry.azurecr.io (required when acr_enabled is true)."
  type        = string
  default     = null

  validation {
    condition     = !var.acr_enabled || var.acr_login_server != null
    error_message = "acr_login_server is required when acr_enabled is true."
  }
}

# ---------------------------------------------------------------------------
# Apps
# ---------------------------------------------------------------------------
variable "apps" {
  description = <<-EOT
    Container apps keyed by name (2-32 lowercase letters, numbers, hyphens).
    min_replicas = 0 scales to zero when idle (no cost while idle). target_port = null means no ingress (background worker).
  EOT
  type = map(object({
    image         = string
    cpu           = optional(number, 0.25)
    memory        = optional(string, "0.5Gi")
    min_replicas  = optional(number, 0)
    max_replicas  = optional(number, 3)
    target_port   = optional(number)
    external      = optional(bool, true)
    env           = optional(map(string), {})
    command       = optional(list(string))
    args          = optional(list(string))
    health_path   = optional(string)
    revision_mode = optional(string, "Single")
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.apps) : can(regex("^[a-z][a-z0-9-]{0,30}[a-z0-9]$", k))])
    error_message = "App names must be 2-32 characters: lowercase letters, numbers and hyphens, starting with a letter."
  }

  validation {
    condition     = alltrue([for a in values(var.apps) : a.min_replicas >= 0 && a.max_replicas >= max(a.min_replicas, 1) && a.max_replicas <= 300])
    error_message = "Each app needs 0 <= min_replicas <= max_replicas <= 300 and max_replicas >= 1."
  }

  validation {
    condition     = alltrue([for a in values(var.apps) : contains(["Single", "Multiple"], a.revision_mode)])
    error_message = "revision_mode must be Single or Multiple."
  }
}
