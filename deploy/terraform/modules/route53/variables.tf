variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "domain_name" {
  type = string
}

variable "api_subdomain" {
  type    = string
  default = "api"
}

variable "admin_subdomain" {
  type    = string
  default = "admin"
}

variable "api_gateway_url" {
  type = string
}

variable "health_check_path" {
  type    = string
  default = "/health"
}

variable "vercel_root_ip" {
  type    = string
  default = "76.76.21.21"
}

variable "vercel_cname" {
  type    = string
  default = "cname.vercel-dns.com"
}

