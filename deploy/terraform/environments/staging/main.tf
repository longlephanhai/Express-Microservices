terraform {
  required_version = ">= 1.5.0"

  # Uncomment and set your S3 bucket for isolated staging remote state:
  # backend "s3" {
  #   bucket       = "your-terraform-state-bucket"
  #   key          = "express-microservices/staging/terraform.tfstate"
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
      Environment = "staging"
      ManagedBy   = "Terraform"
    }
  }
}

provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

provider "render" {
  api_key  = var.render_api_key
  owner_id = var.render_owner_id
}

module "rds" {
  source = "../../modules/rds"

  project_name               = var.project_name
  environment                = "staging"
  db_name                    = var.db_name
  db_username                = var.db_username
  db_password                = var.db_password
  db_instance_class          = var.db_instance_class
  db_multi_az                = false
  db_backup_retention_period = 1
  db_deletion_protection     = false
  db_skip_final_snapshot     = true
  allowed_cidr_blocks        = var.allowed_cidr_blocks
}

module "render" {
  source = "../../modules/render"
  count  = var.enable_render ? 1 : 0

  environment             = "staging"
  render_region           = var.render_region
  render_plan             = var.render_plan
  container_registry_base = var.container_registry_base
  image_tag               = var.image_tag
  registry_credential_id  = var.registry_credential_id
  num_instances           = 1
  enable_autoscaling      = false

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

module "monitoring" {
  source = "../../modules/monitoring"

  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }

  project_name   = var.project_name
  environment    = "staging"
  rds_identifier = module.rds.identifier
  alert_email    = var.alert_email
}

