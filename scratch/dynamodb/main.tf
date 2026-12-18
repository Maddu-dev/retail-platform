provider "aws" {
  region = "us-east-1"
}

module "dynamodb" {
    source = "../../modules/dynamodb"
    table_name = "retail-carts-dev"
}