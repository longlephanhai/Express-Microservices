terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

data "aws_route53_zone" "main" {
  name         = "${var.domain_name}."
  private_zone = false
}

locals {
  gateway_hostname = replace(replace(var.api_gateway_url, "https://", ""), "/", "")
}

# API Gateway -> Render Web Service
resource "aws_route53_record" "api" {
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = "${var.api_subdomain}.${var.domain_name}"
  type            = "CNAME"
  ttl             = 300
  allow_overwrite = true
  records         = [local.gateway_hostname]
}

# Frontend (Next.js) & Admin (Vite) -> Vercel
resource "aws_route53_record" "root" {
  count           = var.manage_root_record ? 1 : 0
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = var.domain_name
  type            = "A"
  ttl             = 300
  allow_overwrite = true
  records         = [var.vercel_root_ip]
}

resource "aws_route53_record" "www" {
  count           = var.manage_subdomain_records ? 1 : 0
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = "www.${var.domain_name}"
  type            = "CNAME"
  ttl             = 300
  allow_overwrite = true
  records         = [coalesce(var.vercel_www_cname, var.vercel_cname)]
}

resource "aws_route53_record" "admin" {
  count           = var.manage_subdomain_records ? 1 : 0
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = "${var.admin_subdomain}.${var.domain_name}"
  type            = "CNAME"
  ttl             = 300
  allow_overwrite = true
  records         = [coalesce(var.vercel_admin_cname, var.vercel_cname)]
}

# DNS Security Records (CAA, SPF, DMARC)
resource "aws_route53_record" "caa" {
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = var.domain_name
  type            = "CAA"
  ttl             = 3600
  allow_overwrite = true
  records = [
    "0 issue \"letsencrypt.org\"",
    "0 issue \"pki.goog\"",
  ]
}

resource "aws_route53_record" "spf" {
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = var.domain_name
  type            = "TXT"
  ttl             = 3600
  allow_overwrite = true
  records         = ["v=spf1 -all"]
}

resource "aws_route53_record" "dmarc" {
  zone_id         = data.aws_route53_zone.main.zone_id
  name            = "_dmarc.${var.domain_name}"
  type            = "TXT"
  ttl             = 3600
  allow_overwrite = true
  records         = ["v=DMARC1; p=reject;"]
}

# External HTTPS Health Check for API Gateway
resource "aws_route53_health_check" "api_gateway" {
  fqdn              = "${var.api_subdomain}.${var.domain_name}"
  port              = 443
  type              = "HTTPS"
  resource_path     = var.health_check_path
  failure_threshold = 3
  request_interval  = 30

  tags = {
    Name = "${var.project_name}-${var.environment}-api-health"
  }
}
