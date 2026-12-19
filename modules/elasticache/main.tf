resource "aws_elasticache_subnet_group" "this" {
  name = "${var.name}-subnets"
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "this" {
  name = "${var.name}-sg"
  vpc_id = var.vpc_id
  ingress = {
    from_port = 6379
    to_port = 6379
    cidr_blocks = var.allowed_cidr_blocks
  }
  egress = {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_elasticache_replication_group" "this" {
  replication_group_id = var.name
  description = "retail ${var.name}"
  engine = "redis"
  engine_version = var.engine_version
  node_type = var.node_type
  num_cache_clusters = var.num_cache_nodes
  port = 6379
  subnet_group_name = aws_elasticache_subnet_group.this.name
  security_group_ids = [aws_security_group.this.id]
  automatic_failover_enabled = var.num_cache_nodes > 1
}