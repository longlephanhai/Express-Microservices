output "api_fqdn" {
  value = "${var.api_subdomain}.${var.domain_name}"
}

output "admin_fqdn" {
  value = "${var.admin_subdomain}.${var.domain_name}"
}

output "health_check_id" {
  value = aws_route53_health_check.api_gateway.id
}

