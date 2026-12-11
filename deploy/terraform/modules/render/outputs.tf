output "api_gateway_url" {
  description = "Public URL of the API Gateway on Render"
  value       = render_web_service.gateway.url
}

output "private_service_names" {
  description = "Internal Render Private Service hostnames"
  value = merge(
    { for k, svc in render_private_service.core : k => svc.name },
    { for k, svc in render_private_service.composite : k => svc.name }
  )
}

