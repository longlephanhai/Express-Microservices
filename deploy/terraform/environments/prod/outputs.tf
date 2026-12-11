output "rds_endpoint" {
  value = module.rds.endpoint
}

output "rds_multi_az" {
  value = module.rds.multi_az
}

output "api_gateway_url" {
  value = var.enable_render ? module.render[0].api_gateway_url : null
}

output "custom_api_url" {
  value = var.enable_route53 && var.enable_render && var.domain_name != "" ? "https://${module.route53[0].api_fqdn}" : null
}

output "private_services" {
  value = var.enable_render ? module.render[0].private_service_names : {}
}

