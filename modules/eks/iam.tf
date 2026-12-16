# --- cluster IAM role: what the KUBERNETES CONTROL PLANE assumes ---
data "aws_iam_policy_document" "eks_assume" {
    statement {
      effect = "Allow"
      actions = ["sts:AssumeRole"]
    
    principals{
        type = "Service"
        identifiers = ["eks.amazonaws.com"]
    }
    }  

}

resource "aws_iam_role" "cluster" {
    name = "${var.cluster_name}-cluster-role"
    assume_role_policy = data.aws_iam_policy_document.eks_assume.json
  
}

resource "aws_iam_role_policy_attachment" "cluster_policy" {
    policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
    role = aws_iam_role.cluster.name
}

# --- node IAM role: what each WORKER EC2 assumes ---
data "aws_iam_policy_document" "node_assume" {
    statement {
      effect = "Allow"
      actions = ["sts:AssumeRole"]
      principals {
        type = "Service"
        identifiers = ["ec2.amazonaws.com"]
      }
    }
  
}

resource "aws_iam_role" "node" {
    name = "${var.cluster_name}-node-role"
    assume_role_policy = data.aws_iam_policy_document.node_assume.json
  
}

resource "aws_iam_role_policy_attachment" "node_worker" {
    policy_arn = "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy"
    role = aws_iam_role.node.name
}

resource "aws_iam_role_policy_attachment" "node_ecr" {
    policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly"
    role = aws_iam_role.node.name
  
}

# NOTE: AmazonEKS_CNI_Policy is attached directly here for labs. In prod it
# moves to an IRSA role for the vpc-cni SA (least privilege) — module 6.
resource "aws_iam_role_policy_attachment" "node_cni" {
    policy_arn = "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy"
    role = aws_iam_role.node.name
  
}