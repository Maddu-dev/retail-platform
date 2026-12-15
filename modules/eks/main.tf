# Security groups first — the 3 rules every EKS setup needs

resource "aws_security_group" "cluster" {
    name = "${var.cluster_name}-cluster-sg"
    vpc_id = var.vpc_id
    ingress = {
        from_port = 443
        to_port = 443
        protocol = "tcp"
        security_groups = [aws_security_group.node.id]
    }
    egress { 
        from_port = 0 
        to_port = 0 
        protocol = "-1" 
        cidr_blocks = ["0.0.0.0/0"] 
    }
    tags = { Name = "${var.cluster_name}-cluster-sg"}
  
}

resource "aws_security_group" "node" {
    name = "${var.cluster_name}-node-sg"
    vpc_id = var.vpc_id
    ingress {
        description = "cluster -> kubelet/webhooks"
        from_port = 443
        to_port = 443
        protocol = "tcp"
        security_groups = [aws_security_group.cluster.id]
    }
    ingress {
        description = "cluster -> kubelet"
        from_port = 10250
        to_port = 10250
        protocol = "tcp"
        security_groups = [aws_security_group.cluster.id]

    }
    ingress {
        description = "node-to-node (DNS, logs, metrics)"
        from_port = 0
        to_port = 65535
        protocol = "-1"
        self = true
    }
    egress { 
        from_port = 0 
        to_port = 0 
        protocol = "-1" 
        cidr_blocks = ["0.0.0.0/0"] 
    }
    tags = { Name = "${var.cluster_name}-node-sg"}
  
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

    instance_types = var.instance_types
    ami_type = "AL2023_x86_64_STANDARD"
    disk_size = 20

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
    url = aws_eks_cluster.this.identity[0].oidc.issuer
  
}