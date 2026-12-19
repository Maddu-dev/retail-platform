variable "broker_name" {
  type = string
}

variable "host_instance_type" {
  type = string
  default = "mq.t3.micro"
}

variable "vpc_id" {
  type = string
}

variable "subnet_ids" {
  type = list(string)
}

variable "allowed_cidr_blocks" {
  type = list(string)
}

variable "engine_version" {
  type = string
  default = "3.13"
}

variable "deployment_mode" {
  type = string
}

variable "username" {
  type = string
}

variable "password" {
  type = string
  sensitive = true
}