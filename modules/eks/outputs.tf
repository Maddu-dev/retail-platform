output "cluster_name"   { value = aws_eks_cluster.this.name }
output "endpoint"       { value = aws_eks_cluster.this.endpoint }
output "ca"             { value = aws_eks_cluster.this.certificate_authority[0].data }
output "node_sg_id"     { value = aws_security_group.node.id }
output "eso_role_arn" { value = aws_iam_role.eso.arn}