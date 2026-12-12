variable "bucket_name" {
    type = string 
}

variable "lock_table" {
    type = string
}

variable "allow_destroy" {
    type = bool
    default = false  
}

output "state_bucket" { 
    value = aws_s3_bucket.state.bucket 
}
