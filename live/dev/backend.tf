terraform {
  backend "s3" {
    bucket = "retail-tfstate-maddu-001"
    key = "dev/terraform.tfstate"
    region = "us-east-1"
    use_lockfile = true
    encrypt = true
    
  }
}