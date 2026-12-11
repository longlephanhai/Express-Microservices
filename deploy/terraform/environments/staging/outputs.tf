output "rds_endpoint" {
  value = module.rds.endpoint
}

output "api_gateway_url" {
  value = var.enable_render ? module.render[0].api_gateway_url : null
}

output "private_services" {
  value = var.enable_render ? module.render[0].private_service_names : {}
}

