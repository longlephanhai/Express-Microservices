terraform {
  required_version = ">= 1.5.0"

  # Uncomment and set your S3 bucket for isolated production remote state:
  # backend "s3" {
  #   bucket       = "your-terraform-state-bucket"
  #   key          = "express-microservices/prod/terraform.tfstate"
  #   region       = "ap-southeast-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    render = {
      source  = "render-oss/render"
      version = ">= 1.9.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "prod"
      ManagedBy   = "Terraform"
    }
  }
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = "prod"
      ManagedBy   = "Terraform"
    }
  }
}

provider "render" {
  api_key  = var.render_api_key
  owner_id = var.render_owner_id
}

module "rds" {
  source = "../../modules/rds"

  project_name               = var.project_name
  environment                = "prod"
  db_name                    = var.db_name
  db_username                = var.db_username
  db_password                = var.db_password
  db_instance_class          = var.db_instance_class
  db_multi_az                = var.db_multi_az
  db_backup_retention_period = var.db_backup_retention_period
  db_deletion_protection     = var.db_deletion_protection
  db_skip_final_snapshot     = var.db_skip_final_snapshot
  allowed_cidr_blocks        = var.allowed_cidr_blocks
}

module "render" {
  source = "../../modules/render"
  count  = var.enable_render ? 1 : 0

  environment              = "prod"
  render_region            = var.render_region
  render_plan              = var.render_plan
  container_registry_base  = var.container_registry_base
  image_tag                = var.image_tag
  registry_credential_id   = var.registry_credential_id
  num_instances            = var.num_instances
  enable_autoscaling       = var.enable_autoscaling
  autoscale_min_instances  = var.autoscale_min_instances
  autoscale_max_instances  = var.autoscale_max_instances
  autoscale_cpu_percent    = var.autoscale_cpu_percent
  autoscale_memory_percent = var.autoscale_memory_percent

  gateway_custom_domains = var.enable_route53 && var.domain_name != "" ? [
    "${var.api_subdomain}.${var.domain_name}"
  ] : []

  db_host     = module.rds.address
  db_port     = module.rds.port
  db_password = var.db_password

  jwt_secret              = var.jwt_secret
  internal_service_secret = var.internal_service_secret
  cors_origins            = var.cors_origins

  core_services = {
    brand = {
      port            = 3001
      port_env        = "BRAND_PORT"
      db_name         = "brand_db"
      db_name_env     = "DB_BRAND_NAME"
      gateway_url_env = "BRAND_SERVICE_URL"
    }
    category = {
      port            = 3002
      port_env        = "CATEGORY_PORT"
      db_name         = "category_db"
      db_name_env     = "DB_CATEGORY_NAME"
      gateway_url_env = "CATEGORY_SERVICE_URL"
    }
    user = {
      port            = 3004
      port_env        = "USER_PORT"
      db_name         = "user_db"
      db_name_env     = "DB_USER_NAME"
      gateway_url_env = "USER_SERVICE_URL"
      extra_env_vars  = { EXPIRATION_TIME = var.expiration_time }
    }
    cart = {
      port            = 3005
      port_env        = "CART_PORT"
      db_name         = "cart_db"
      db_name_env     = "DB_CART_NAME"
      gateway_url_env = "CART_SERVICE_URL"
    }
    order = {
      port            = 3006
      port_env        = "ORDER_PORT"
      db_name         = "order_db"
      db_name_env     = "DB_ORDER_NAME"
      gateway_url_env = "ORDER_SERVICE_URL"
    }
  }

  composite_services = {
    product = {
      port            = 3003
      port_env        = "PRODUCT_PORT"
      db_name         = "product_db"
      db_name_env     = "DB_PRODUCT_NAME"
      gateway_url_env = "PRODUCT_SERVICE_URL"
      upstream_core_services = {
        BRAND_SERVICE_URL    = "brand"
        CATEGORY_SERVICE_URL = "category"
      }
    }
  }
}

module "route53" {
  source = "../../modules/route53"
  count  = var.enable_route53 && var.enable_render && var.domain_name != "" ? 1 : 0

  project_name       = var.project_name
  environment        = "prod"
  domain_name        = var.domain_name
  api_subdomain      = var.api_subdomain
  admin_subdomain    = var.admin_subdomain
  api_gateway_url    = module.render[0].api_gateway_url
  vercel_root_ip     = var.vercel_root_ip
  vercel_cname       = var.vercel_cname
  vercel_www_cname   = var.vercel_www_cname
  vercel_admin_cname = var.vercel_admin_cname
}

module "monitoring" {
  source = "../../modules/monitoring"
  count  = var.enable_monitoring ? 1 : 0

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project_name            = var.project_name
  environment             = "prod"
  rds_identifier          = module.rds.identifier
  enable_route53_alarm    = var.enable_route53 && var.enable_render && var.domain_name != ""
  route53_health_check_id = var.enable_route53 && var.enable_render && var.domain_name != "" ? module.route53[0].health_check_id : ""
  alert_email             = var.alert_email
}

