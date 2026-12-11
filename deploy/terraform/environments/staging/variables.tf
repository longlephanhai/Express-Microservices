variable "project_name" {
  type    = string
  default = "express-microservices"
}

variable "aws_region" {
  type    = string
  default = "ap-southeast-1"
}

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

variable "allowed_cidr_blocks" {
  type = list(string)
}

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
  default = "starter"
}

variable "container_registry_base" {
  type = string
}

variable "image_tag" {
  type    = string
  default = "dev"
}

variable "registry_credential_id" {
  type    = string
  default = null
}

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
  default = "https://staging.yourdomain.com"
}

variable "alert_email" {
  type    = string
  default = ""
}

