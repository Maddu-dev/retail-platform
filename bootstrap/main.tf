provider "aws" {
  region = var.region
}


resource "aws_s3_bucket" "state" {
    bucket = var.bucket_name
    force_destroy = var.allow_destroy
    tags = { Name = "retail-terraform-state"}

}

resource "aws_s3_bucket_versioning" "state" {
    bucket = aws_s3_bucket.state.id
    versioning_configuration {
        status = "Enabled"
    }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state"{
    bucket = aws_s3_bucket.state.id
    rule {
        apply_server_side_encryption_by_default{
            sse_algorithm = "AES256"
        }
    }
}

resource "aws_s3_bucket_public_access_block" "state_bucket" {
    bucket = aws_s3_bucket.state.id
    block_public_acls = true
    block_public_policy = true
    ignore_public_acls = true
    restrict_public_buckets = true
  
}