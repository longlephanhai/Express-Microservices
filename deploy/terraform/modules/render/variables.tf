variable "environment" {
  type = string
}

variable "render_region" {
  type    = string
  default = "singapore"
}

variable "render_plan" {
  type    = string
  default = "free"
}

variable "use_private_services" {
  description = "Optional override: true for Private Services (starter+), false for Web Services (free)"
  type        = bool
  default     = null
}

variable "container_registry_base" {
  type = string
}

variable "image_tag" {
  type    = string
  default = "latest"
}

variable "registry_credential_id" {
  type    = string
  default = null
}

variable "num_instances" {
  type    = number
  default = 1
}

variable "enable_autoscaling" {
  type    = bool
  default = false
}

variable "autoscale_min_instances" {
  type    = number
  default = 1
}

variable "autoscale_max_instances" {
  type    = number
  default = 4
}

variable "autoscale_cpu_percent" {
  type    = number
  default = 70
}

variable "autoscale_memory_percent" {
  type    = number
  default = 80
}

# Database connection info
variable "db_host" {
  type = string
}

variable "db_port" {
  type = number
}

variable "db_password" {
  type      = string
  sensitive = true
}

# Security & CORS
variable "jwt_secret" {
  type      = string
  sensitive = true
}

variable "internal_service_secret" {
  type      = string
  sensitive = true
}

variable "cors_origins" {
  type = string
}

# Gateway settings
variable "gateway_name" {
  type    = string
  default = "api-gateway"
}

variable "gateway_port" {
  type    = number
  default = 3000
}

variable "gateway_health_check_path" {
  type    = string
  default = "/health"
}

variable "gateway_custom_domains" {
  type    = list(string)
  default = []
}

# Service catalogs
variable "core_services" {
  type = map(object({
    port            = number
    port_env        = string
    db_name         = string
    db_name_env     = string
    gateway_url_env = string
    extra_env_vars  = optional(map(string), {})
  }))
}

variable "composite_services" {
  type = map(object({
    port                   = number
    port_env               = string
    db_name                = string
    db_name_env            = string
    gateway_url_env        = string
    upstream_core_services = optional(map(string), {})
    extra_env_vars         = optional(map(string), {})
  }))
  default = {}
}

