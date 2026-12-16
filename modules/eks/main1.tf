# --- security groups: EMPTY. Rules live in aws_security_group_rule below. ---
resource "aws_security_group" "cluster" {
  name   = "${var.cluster_name}-cluster-sg"
  vpc_id = var.vpc_id
  tags   = { Name = "${var.cluster_name}-cluster-sg" }
}

resource "aws_security_group" "node" {
  name   = "${var.cluster_name}-node-sg"
  vpc_id = var.vpc_id
  tags   = { Name = "${var.cluster_name}-node-sg" }
}

# --- rules (decoupled — this is what breaks the cycle) ---
resource "aws_security_group_rule" "cluster_from_nodes" {
  description              = "nodes -> API server"
  type                     = "ingress"
  security_group_id        = aws_security_group.cluster.id
  source_security_group_id = aws_security_group.node.id
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_cluster_kubelet" {
  description              = "cluster -> kubelet webhooks"
  type                     = "ingress"
  security_group_id        = aws_security_group.node.id
  source_security_group_id = aws_security_group.cluster.id
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_cluster_10250" {
  description              = "cluster -> kubelet"
  type                     = "ingress"
  security_group_id        = aws_security_group.node.id
  source_security_group_id = aws_security_group.cluster.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_nodes" {
  description       = "node-to-node (DNS, logs, metrics)"
  type              = "ingress"
  security_group_id = aws_security_group.node.id
  self              = true
  from_port         = 0
  to_port           = 65535
  protocol          = "-1"
}

# both SGs also get default egress-all (implicit allow-all on create; fine for labs)

# --- launch template: the ONLY way to attach a custom SG to managed nodes ---
data "aws_ssm_parameter" "node_ami" {
  name = "/aws/service/eks/optimized-ami/${var.cluster_version}/amazon-linux-2/recommended/image_id"
}

resource "aws_launch_template" "node" {
  name_prefix   = "${var.cluster_name}-node-"
  image_id      = data.aws_ssm_parameter.node_ami.value
  instance_type = var.instance_types[0]

  vpc_security_group_ids = [aws_security_group.node.id, aws_security_group.cluster.id]

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size = 20
      volume_type = "gp3"
    }
  }

  lifecycle { create_before_destroy = true }
}

# --- node group: uses the launch template ---
resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "default"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = var.subnet_ids

  scaling_config {
    desired_size = var.desired_size
    max_size     = var.max_size
    min_size     = var.min_size
  }

  launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
  }

  depends_on = [
    aws_iam_role_policy_attachment.node_worker,
    aws_iam_role_policy_attachment.node_ecr,
    aws_iam_role_policy_attachment.node_cni,
  ]

  lifecycle { ignore_changes = [scaling_config[0].desired_size] }
}