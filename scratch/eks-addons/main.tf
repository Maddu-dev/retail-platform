provider "aws" {
    region = "us-east-1"
}

data "aws_eks_cluster" "this" {
  name = "retail-dev"
}

data "aws_eks_cluster_auth" "this" {
    name = "retail-dev"
  
}

provider "helm" {
    kubernetes = {
      host = data.aws_eks_cluster.this.endpoint
      cluster_ca_certificate = base64decode((data.aws_eks_cluster.this.certificate_authority[0].data))
      token = data.aws_eks_cluster_auth.this.token
    }
  
}

module "addons" {
    source = "../../modules/eks-addons"
    cluster_name = "retail-dev"
}