output "api_gateway_url" {
  description = "Public URL of the API Gateway on Render"
  value       = render_web_service.gateway.url
}

output "private_service_names" {
  description = "Internal service endpoints (private hostname on paid plans or public URL on free plan)"
  value       = merge(local.core_urls, local.composite_urls)
}
