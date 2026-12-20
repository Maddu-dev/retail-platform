terraform {
  required_version = ">= 1.17"
  required_providers {
    aws = {
        source = "hashicorp/aws"
        version = "~> 6.0"
    }
    helm = {
        source = "hashicorp/helm"
        version = "~> 3.0"
    }
    random = {
        source = "hashicorp/random"
        version = "~> 3.0"
    }
  }
}

provider "aws" {
  region = var.region
}

provider "helm" {

    kubernetes = {
      host = module.eks.cluster_endpoint
      cluster_ca_certificate = base64decode(module.eks.cluster_ca_certificate)
      exec = {
        api_version = "client.authentication.k8s.io/v1beta1"
        command = "aws"
        args = [ "eks", "get-token", "--cluster-name", module.eks.cluster_name ]
      }
    }
  
}

locals {
  env = "dev"
}

resource "random_password" "catalog_db" {
    length = 24
    special = false
    count = var.generate_passwords ? 1 : 0
  
}

resource "random_password" "orders_db" {
    length = 24
    special = false
    count = var.generate_passwords ? 1 : 0
  
}

resource "random_password" "mq" {
  length = 24
  special = false
  count = var.generate_passwords ? 1 : 0
}

module "vpc" {
  source = "../../modules/vpc"
  name = "retail-${local.env}"
  azs = var.azs
  public_subnets = var.public_subnets
  private_subnets = var.private_subnets
  single_nat_gateway = true
}

module "eks" {
  source = "../../modules/eks"
  cluster_name = "retail-${local.env}"
  cluster_version = var.cluster_version
  vpc_id = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids
}

module "eks_addons" {
    source = "../../modules/eks-addons"
    cluster_name = module.eks.cluster_name
    enable_keda = true
    enable_monitoring = false
    eso_role_arn = module.eks.eso_role_arn 
    depends_on = [ module.eks ]
  
}

module "rds_catalog" {
  source = "../../modules/rds"
  identifier = "retail-catalog-${local.env}"
  db_name = "catalog"
  username = "catalog_user"
  password = var.generate_passwords ? random_password.catalog_db[0].result : var.catalog_db_password
  vpc_id = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids
  allowed_cidr_blocks = [var.vpc_cidr]
}

module "rds_orders" {
    source = "../../modules/rds"
    identifier = "retail-orders-${local.env}"
    db_name = "orders"
    username = "orders_user"
    password = var.generate_passwords ? random_password.orders_db[0].result : var.orders_db_password
    vpc_id = module.vpc.vpc_id
    subnet_ids = module.vpc.private_subnet_ids
    allowed_cidr_blocks = [var.vpc_cidr]
  
}

module "redis" {
  source              = "../../modules/elasticache"
  name                = "retail-checkout-${local.env}"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = [var.vpc_cidr]
}

module "mq" {
  source              = "../../modules/mq"
  broker_name         = "retail-orders-${local.env}"
  vpc_id              = module.vpc.vpc_id
  subnet_ids          = module.vpc.private_subnet_ids
  allowed_cidr_blocks = [var.vpc_cidr]
  deployment_mode = var.deployment_mode
  
  username            = "retail_mq"
  password            = var.generate_passwords ? random_password.mq[0].result : var.mq_password
}

module "dynamodb" {
  source     = "../../modules/dynamodb"
  table_name = "retail-carts-${local.env}"
}

module "secrets" {
  source = "../../modules/secrets"
  secrets = {
    "retail/dev/catalog/db-user"     = module.rds_catalog.username
    "retail/dev/catalog/db-password" = var.generate_passwords ? random_password.catalog_db[0].result : var.catalog_db_password
    "retail/dev/orders/db-user"      = module.rds_orders.username
    "retail/dev/orders/db-password"  = var.generate_passwords ? random_password.orders_db[0].result : var.orders_db_password
    "retail/dev/orders/mq-user"      = "retail_mq"
    "retail/dev/orders/mq-password"  = var.generate_passwords ? random_password.mq[0].result : var.mq_password
    "retail/dev/checkout/redis-url"  = "redis://${module.redis.primary_endpoint}:6379"
}
}