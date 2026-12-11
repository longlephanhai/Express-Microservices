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
  is_free_plan = var.render_plan == "free"
  is_private   = var.use_private_services != null ? var.use_private_services : !local.is_free_plan

  effective_num_instances = local.is_free_plan || var.enable_autoscaling ? null : var.num_instances
  effective_shutdown      = local.is_free_plan ? null : 30

  autoscaling_config = !local.is_free_plan && var.enable_autoscaling ? {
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

  core_env_vars = {
    for k, svc in var.core_services : k => merge(
      {
        "NODE_ENV"                = { value = "production" }
        "PORT"                    = { value = tostring(svc.port) }
        (svc.port_env)            = { value = tostring(svc.port) }
        "DB_HOST"                 = { value = var.db_host }
        "DB_PORT"                 = { value = tostring(var.db_port) }
        "DB_USERNAME"             = { value = "${k}_svc" }
        "DB_PASSWORD"             = { value = var.db_password }
        "DB_NAME"                 = { value = svc.db_name }
        (svc.db_name_env)         = { value = svc.db_name }
        "DB_TYPE"                 = { value = "mysql" }
        "DB_SSL"                  = { value = "true" }
        "JWT_SECRET"              = { value = var.jwt_secret }
        "INTERNAL_SERVICE_SECRET" = { value = var.internal_service_secret }
      },
      { for ek, ev in svc.extra_env_vars : ek => { value = ev } }
    )
  }

  core_urls = local.is_private ? {
    for k, svc in var.core_services :
    k => "http://${render_private_service.core[k].name}:${svc.port}"
    } : {
    for k, svc in var.core_services :
    k => render_web_service.core_public[k].url
  }

  composite_env_vars = {
    for k, svc in var.composite_services : k => merge(
      {
        "NODE_ENV"                = { value = "production" }
        "PORT"                    = { value = tostring(svc.port) }
        (svc.port_env)            = { value = tostring(svc.port) }
        "DB_HOST"                 = { value = var.db_host }
        "DB_PORT"                 = { value = tostring(var.db_port) }
        "DB_USERNAME"             = { value = "${k}_svc" }
        "DB_PASSWORD"             = { value = var.db_password }
        "DB_NAME"                 = { value = svc.db_name }
        (svc.db_name_env)         = { value = svc.db_name }
        "DB_TYPE"                 = { value = "mysql" }
        "DB_SSL"                  = { value = "true" }
        "JWT_SECRET"              = { value = var.jwt_secret }
        "INTERNAL_SERVICE_SECRET" = { value = var.internal_service_secret }
      },
      {
        for env_name, target_key in svc.upstream_core_services :
        env_name => { value = local.core_urls[target_key] }
      },
      { for ek, ev in svc.extra_env_vars : ek => { value = ev } }
    )
  }

  composite_urls = local.is_private ? {
    for k, svc in var.composite_services :
    k => "http://${render_private_service.composite[k].name}:${svc.port}"
    } : {
    for k, svc in var.composite_services :
    k => render_web_service.composite_public[k].url
  }

  all_upstream_env_vars = merge(
    {
      for k, svc in var.core_services :
      svc.gateway_url_env => { value = local.core_urls[k] }
    },
    {
      for k, svc in var.composite_services :
      svc.gateway_url_env => { value = local.composite_urls[k] }
    }
  )
}

# ------------------------------------------------------------------------------
# Tier 1: Core Microservices (Private Services on paid plans; Web Services on free plan)
# ------------------------------------------------------------------------------
resource "render_private_service" "core" {
  for_each = local.is_private ? var.core_services : {}

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  num_instances              = local.effective_num_instances
  max_shutdown_delay_seconds = local.effective_shutdown
  autoscaling                = local.autoscaling_config

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = local.core_env_vars[each.key]
}

resource "render_web_service" "core_public" {
  for_each = local.is_private ? {} : var.core_services

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  health_check_path          = "/health"
  num_instances              = local.effective_num_instances
  max_shutdown_delay_seconds = local.effective_shutdown

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = local.core_env_vars[each.key]
}

# ------------------------------------------------------------------------------
# Tier 2: Composite Microservices (call Tier 1 services)
# ------------------------------------------------------------------------------
resource "render_private_service" "composite" {
  for_each = local.is_private ? var.composite_services : {}

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  num_instances              = local.effective_num_instances
  max_shutdown_delay_seconds = local.effective_shutdown
  autoscaling                = local.autoscaling_config

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = local.composite_env_vars[each.key]
}

resource "render_web_service" "composite_public" {
  for_each = local.is_private ? {} : var.composite_services

  name                       = "${var.environment}-${each.key}-service"
  plan                       = var.render_plan
  region                     = var.render_region
  health_check_path          = "/health"
  num_instances              = local.effective_num_instances
  max_shutdown_delay_seconds = local.effective_shutdown

  runtime_source = {
    image = {
      image_url              = "${var.container_registry_base}/${each.key}-service"
      tag                    = var.image_tag
      registry_credential_id = var.registry_credential_id
    }
  }

  env_vars = local.composite_env_vars[each.key]
}

# ------------------------------------------------------------------------------
# Tier 3: Public API Gateway (Render Managed Load Balancer + HTTPS)
# ------------------------------------------------------------------------------
resource "render_web_service" "gateway" {
  name                       = "${var.environment}-${var.gateway_name}"
  plan                       = var.render_plan
  region                     = var.render_region
  health_check_path          = var.gateway_health_check_path
  num_instances              = local.effective_num_instances
  max_shutdown_delay_seconds = local.effective_shutdown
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

  lifecycle {
    ignore_changes = [maintenance_mode]
  }
}
