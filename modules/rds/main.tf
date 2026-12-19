resource "aws_db_subnet_group" "this" {
    name = "${var.identifier}-subnets"
    subnet_ids = var.subnet_ids
    tags = {
      Name = "${var.identifier}-subnets"
    }
}

resource "aws_security_group" "this" {
  name = "${var.identifier}-sg"
  vpc_id = var.vpc_id
  ingress = {
    from_port = 3306
    to_port = 3306
    protocol = "tcp"
    cidr_blocks = var.allowed_cidr_blocks
  }
  egress = {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  tags = {
    Name = "${var.identifier}-sg"
  }
}

resource "aws_db_instance" "this" {
    identifier = var.identifier
    engine = "mysql"
    engine_version = var.engine_version
    instance_class = var.instance_class
    allocated_storage = var.allocated_storage
    multi_az = var.multi_az

    db_name = var.db_name
    username = var.username
    password = var.password
    port = 3306

    db_subnet_group_name = aws_db_subnet_group.this.name
    vpc_security_group_ids = [aws_db_subnet_group.this.id]
    publicly_accessible = false

    skip_final_snapshot = var.skip_final_snapshot
    deletion_protection = false 
    tags = {
      Name = var.identifier
    }
  
}
