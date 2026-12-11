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

variable "manage_root_record" {
  description = "Create apex A record for root domain (set false if already configured in Route 53)"
  type        = bool
  default     = false
}

variable "manage_subdomain_records" {
  description = "Create CNAME records for www and admin subdomains pointing to Vercel"
  type        = bool
  default     = true
}

variable "vercel_root_ip" {
  type    = string
  default = "76.76.21.21"
}

variable "vercel_cname" {
  type    = string
  default = "cname.vercel-dns.com"
}

variable "vercel_www_cname" {
  type    = string
  default = null
}

variable "vercel_admin_cname" {
  type    = string
  default = null
}

