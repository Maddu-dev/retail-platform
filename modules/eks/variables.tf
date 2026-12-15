variable "cluster_name"    { 
    type = string 
}
variable "cluster_version" { 
    type = string
    default = "1.33" 
}
variable "vpc_id"          { 
    type = string 
}
variable "subnet_ids"      { 
    type = list(string) 
}

variable "instance_types"  { 
    type = list(string)
    default = ["t3.medium"] 
}
variable "min_size"        { 
    type = number
    default = 1 
}
variable "max_size"        { 
    type = number 
    default = 4 
}
variable "desired_size"    { 
    type = number
    default = 2 
}

variable "enable_public_endpoint" {
  type        = bool
  default     = true
  description = "playground/lab convenience. Prod: false + private access only"
}