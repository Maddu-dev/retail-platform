# Security groups first — the 3 rules every EKS setup needs

resource "aws_security_group" "cluster" {
    name = "${var.cluster_name}-cluster-sg"
    vpc_id = var.vpc_id
    tags = { Name = "${var.cluster_name}-cluster-sg"} 
}

resource "aws_security_group" "node" {
    name = "${var.cluster_name}-node-sg"
    vpc_id = var.vpc_id
    tags = { Name = "${var.cluster_name}-node-sg"}
  
}

# --- rules (decoupled — this is what breaks the cycle) ---
resource "aws_security_group_rule" "cluster_from_nodes" {
  description              = "nodes to API server"
  type                     = "ingress"
  security_group_id        = aws_security_group.cluster.id
  source_security_group_id = aws_security_group.node.id
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_cluster_kubelet" {
  description              = "cluster to kubelet webhooks"
  type                     = "ingress"
  security_group_id        = aws_security_group.node.id
  source_security_group_id = aws_security_group.cluster.id
  from_port                = 443
  to_port                  = 443
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_cluster_10250" {
  description              = "cluster to kubelet"
  type                     = "ingress"
  security_group_id        = aws_security_group.node.id
  source_security_group_id = aws_security_group.cluster.id
  from_port                = 10250
  to_port                  = 10250
  protocol                 = "tcp"
}

resource "aws_security_group_rule" "node_from_nodes" {
  description       = "node to node (DNS, logs, metrics)"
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
  name = "/aws/service/eks/optimized-ami/${var.cluster_version}/amazon-linux-2023/x86_64/standard/recommended/image_id"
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



resource "aws_eks_cluster" "this" {
    name = var.cluster_name
    version = var.cluster_version
    role_arn = aws_iam_role.cluster.arn

    vpc_config {
      subnet_ids = var.subnet_ids
      security_group_ids = [aws_security_group.cluster.id]
      endpoint_public_access = true
      endpoint_private_access = true
    }
    depends_on = [ aws_iam_role_policy_attachment.cluster_policy ]
}

resource "aws_eks_node_group" "this"{
    cluster_name = aws_eks_cluster.this.name
    node_group_name = "default"
    node_role_arn = aws_iam_role.node.arn
    subnet_ids = var.subnet_ids

    scaling_config {
      desired_size = var.desired_size
      max_size = var.max_size
      min_size = var.min_size
    }

    launch_template {
    id      = aws_launch_template.node.id
    version = aws_launch_template.node.latest_version
    }

    depends_on = [
        aws_iam_role_policy_attachment.node_cni,
        aws_iam_role_policy_attachment.node_ecr,
        aws_iam_role_policy_attachment.node_worker
     ]

     lifecycle {
       ignore_changes = [ scaling_config[0].desired_size ]
     }
}

# --- addons ---
resource "aws_eks_addon" "vpc_cni" {
    cluster_name = aws_eks_cluster.this.name
    addon_name = "vpc-cni"
  
}

resource "aws_eks_addon" "coredns" {
    cluster_name = aws_eks_cluster.this.name
    addon_name = "coredns"
  
}

resource "aws_eks_addon" "kubeproxy" {
    cluster_name = aws_eks_cluster.this.name
    addon_name = "kube-proxy"
  
}

resource "aws_eks_addon" "ebs_csi" {
    cluster_name = aws_eks_cluster.this.name
    addon_name = "aws-ebs-csi-driver"
}

data "tls_certificate" "this" {
    url = aws_eks_cluster.this.identity[0].oidc[0].issuer  
}

resource "aws_iam_openid_connect_provider" "this" {
    client_id_list = ["sts.amazonaws.com"]
    thumbprint_list = [ data.tls_certificate.this.certificates[0].sha1_fingerprint ]
    url = aws_eks_cluster.this.identity[0].oidc[0].issuer
  
}