resource "aws_security_group" "this" {
    name = "${var.broker_name}-sg"
    vpc_id = var.vpc_id
    ingress = {
        from_port = 5672
        to_port = 5672
        protocol = "tcp"
        cidr_blocks = var.allowed_cidr_blocks
    }
    # ingress = {
    #     from_port = 15672
    #     to_port = 15672
    #     protocol = "tcp"
    #     cidr_blocks = var.allowed_cidr_blocks
    # }
    egress = {
        from_port = 0
        to_port = 0
        protocol = "-1"
        cidr_blocks = ["0.0.0.0/0"]
    }
}

resource "aws_mq_broker" "this" {
   broker_name = var.broker_name
   engine_type = "RabbitMQ"
   engine_version = var.engine_version
   host_instance_type = var.host_instance_type
   deployment_mode = var.deployment_mode
   subnet_ids = var.deployment_mode == "CLUSTER_MULTI_AZ" ? var.subnet_ids :[var.subnet_ids[0]]
   security_groups = [aws_security_group.this.id]
   publicly_accessible = false
   auto_minor_version_upgrade = true

   user {
     username = var.username
     password = var.password
   }
}