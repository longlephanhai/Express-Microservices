variable "project_name" {
  type    = string
  default = "express-microservices"
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}

# RDS
variable "db_name" {
  type    = string
  default = "demo"
}

variable "db_username" {
  type    = string
  default = "dbadmin"
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "db_multi_az" {
  type    = bool
  default = true
}

variable "db_backup_retention_period" {
  type    = number
  default = 7
}

variable "db_deletion_protection" {
  type    = bool
  default = true
}

variable "db_skip_final_snapshot" {
  type    = bool
  default = false
}

variable "allowed_cidr_blocks" {
  type = list(string)
}

# Render
variable "enable_render" {
  type    = bool
  default = true
}

variable "render_api_key" {
  type      = string
  sensitive = true
  default   = null
}

variable "render_owner_id" {
  type      = string
  sensitive = true
  default   = null
}

variable "render_region" {
  type    = string
  default = "singapore"
}

variable "render_plan" {
  type    = string
  default = "free"
}

variable "container_registry_base" {
  type = string
}

variable "image_tag" {
  type    = string
  default = "master"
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
  default = 2
}

variable "autoscale_max_instances" {
  type    = number
  default = 5
}

variable "autoscale_cpu_percent" {
  type    = number
  default = 70
}

variable "autoscale_memory_percent" {
  type    = number
  default = 80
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

variable "expiration_time" {
  type    = string
  default = "1h"
}

variable "cors_origins" {
  type    = string
  default = "https://yourdomain.com,https://admin.yourdomain.com"
}

# Route 53
variable "enable_route53" {
  type    = bool
  default = true
}

variable "domain_name" {
  type    = string
  default = ""
}

variable "api_subdomain" {
  type    = string
  default = "api"
}

variable "admin_subdomain" {
  type    = string
  default = "admin"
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

# Monitoring
variable "enable_monitoring" {
  type    = bool
  default = true
}

variable "alert_email" {
  type    = string
  default = ""
}

