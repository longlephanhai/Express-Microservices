variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "rds_identifier" {
  type = string
}

variable "rds_connections_threshold" {
  type    = number
  default = 50
}

variable "enable_route53_alarm" {
  type    = bool
  default = false
}

variable "route53_health_check_id" {
  type    = string
  default = ""
}

variable "alert_email" {
  type    = string
  default = ""
}

