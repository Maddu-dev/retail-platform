variable "region" {
  type = string
}

variable "cluster_version" {
  type = string
  default = "1.33"
}

variable "azs" {
    type = list(string) 
}

variable "public_subnets" {
  type = list(string)
}

variable "private_subnets" {
    type = list(string) 
}

variable "vpc_cidr" {
  type = string
  default = "10.0.0.0/16"
}

variable "node_type" {
  type = string
  default = "t3.medium"
}

variable "min_size" {
  type = number
  default = 1
}

variable "max_size" {
  type = number
  default = 4
}

variable "desired_size" {
  type = number
  default = 2
}

variable "generate_passwords" {
  type = bool
  default = true
}

variable "catalog_db_password" {
  type = string
  sensitive = true
}

variable "orders_db_password" {
  type = string
  sensitive = true
}

variable "mq_password" {
  type = string
  sensitive = true
}

variable "deployment_mode" {
    type = string
    default = "SINGLE_INSTANCE"
    description = "SINGLE_INSTANCE (1 AZ, no failover - dev) | CLUSTER_MULTI_AZ (active/standby across AZs - prod)"
  
}