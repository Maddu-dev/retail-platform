variable "bucket_name" {
    type = string 
}

variable "allow_destroy" {
    type = bool
    default = false  
}

output "state_bucket" { 
    value = aws_s3_bucket.state.bucket 
}

variable "region" { 
    type = string 
    default = "us-east-1" 
}