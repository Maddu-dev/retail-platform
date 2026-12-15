provider "aws" { region = "us-east-1" }

data "aws_vpc" "this" {
  tags = { Name = "retail-dev" }
}
data "aws_subnets" "private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.this.id]
  }
  tags = { Name = "retail-dev-private-*" }   # tag you set on private subnets
}

module "eks" {
  source          = "../../modules/eks"
  cluster_name    = "retail-dev"
  cluster_version = "1.33"
  vpc_id          = data.aws_vpc.this.id
  subnet_ids      = data.aws_subnets.private.ids
}

output "endpoint" { value = module.eks.endpoint }