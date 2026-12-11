terraform {
  required_version = ">= 1.5.0"

  required_providers {
    render = {
      source  = "render-oss/render"
      version = ">= 1.9.0"
    }
  }
}

locals {
  autoscaling_config = var.enable_autoscaling ? {
    enabled = true
    min     = var.autoscale_min_instances
    max     = var.autoscale_max_instances
    criteria = {
      cpu = {
        enabled    = true
        percentage = var.autoscale_cpu_percent
      }
      memory = {
        enabled    = true
        percentage = var.autoscale_memory_percent
      }
    }
  } : null

  gateway_custom_domains = length(var.gateway_custom_domains) > 0 ? [
    for domain in var.gateway_custom_domains : { name = domain }
  ] : null
}

# Tier 1: Core Private Services (no internal service dependencies)
resource "render_private_service" "core" {
  for_each = var.core_services

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  num_instances              = var.enable_autoscaling ? null : var.num_instances
  max_shutdown_delay_seconds = 30
  autoscaling                = local.autoscaling_config

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = merge(
    {
      "NODE_ENV"                = { value = "production" }
      "PORT"                    = { value = tostring(each.value.port) }
      (each.value.port_env)     = { value = tostring(each.value.port) }
      "DB_HOST"                 = { value = var.db_host }
      "DB_PORT"                 = { value = tostring(var.db_port) }
      "DB_USERNAME"             = { value = "${each.key}_svc" }
      "DB_PASSWORD"             = { value = var.db_password }
      "DB_NAME"                 = { value = each.value.db_name }
      (each.value.db_name_env)  = { value = each.value.db_name }
      "DB_TYPE"                 = { value = "mysql" }
      "DB_SSL"                  = { value = "true" }
      "JWT_SECRET"              = { value = var.jwt_secret }
      "INTERNAL_SERVICE_SECRET" = { value = var.internal_service_secret }
    },
    { for k, v in each.value.extra_env_vars : k => { value = v } }
  )
}

# Tier 2: Composite Private Services (call Tier 1 services over Render private network)
resource "render_private_service" "composite" {
  for_each = var.composite_services

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  num_instances              = var.enable_autoscaling ? null : var.num_instances
  max_shutdown_delay_seconds = 30
  autoscaling                = local.autoscaling_config

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = merge(
    {
      "NODE_ENV"                = { value = "production" }
      "PORT"                    = { value = tostring(each.value.port) }
      (each.value.port_env)     = { value = tostring(each.value.port) }
      "DB_HOST"                 = { value = var.db_host }
      "DB_PORT"                 = { value = tostring(var.db_port) }
      "DB_USERNAME"             = { value = "${each.key}_svc" }
      "DB_PASSWORD"             = { value = var.db_password }
      "DB_NAME"                 = { value = each.value.db_name }
      (each.value.db_name_env)  = { value = each.value.db_name }
      "DB_TYPE"                 = { value = "mysql" }
      "DB_SSL"                  = { value = "true" }
      "JWT_SECRET"              = { value = var.jwt_secret }
      "INTERNAL_SERVICE_SECRET" = { value = var.internal_service_secret }
    },
    {
      for env_name, target_key in each.value.upstream_core_services :
      env_name => {
        value = "http://${render_private_service.core[target_key].name}:${var.core_services[target_key].port}"
      }
    },
    { for k, v in each.value.extra_env_vars : k => { value = v } }
  )
}

locals {
  all_upstream_env_vars = merge(
    {
      for k, svc in var.core_services :
      svc.gateway_url_env => {
        value = "http://${render_private_service.core[k].name}:${svc.port}"
      }
    },
    {
      for k, svc in var.composite_services :
      svc.gateway_url_env => {
        value = "http://${render_private_service.composite[k].name}:${svc.port}"
      }
    }
  )
}

# Tier 3: Public API Gateway (single public entrypoint behind Render Managed LB + HTTPS)
resource "render_web_service" "gateway" {
  name                       = "${var.environment}-${var.gateway_name}"
  plan                       = var.render_plan
  region                     = var.render_region
  health_check_path          = var.gateway_health_check_path
  num_instances              = var.enable_autoscaling ? null : var.num_instances
  max_shutdown_delay_seconds = 30
  autoscaling                = local.autoscaling_config
  custom_domains             = local.gateway_custom_domains

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${var.gateway_name}"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = merge(
    {
      "NODE_ENV"                = { value = "production" }
      "PORT"                    = { value = tostring(var.gateway_port) }
      "GATEWAY_PORT"            = { value = tostring(var.gateway_port) }
      "JWT_SECRET"              = { value = var.jwt_secret }
      "INTERNAL_SERVICE_SECRET" = { value = var.internal_service_secret }
      "CORS_ORIGIN"             = { value = var.cors_origins }
    },
    local.all_upstream_env_vars
  )
}

