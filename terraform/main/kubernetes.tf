# The pipeline needs access inside the cluster too: the apply role creates the namespace,
# the plan role reads it back on pull requests.
locals {
  pipeline_access = {
    terraform = "AmazonEKSClusterAdminPolicy"
    plan      = "AmazonEKSViewPolicy"
  }
}

data "aws_iam_role" "pipeline" {
  for_each = local.pipeline_access

  name = "${var.name}-ci-${each.key}"
}

resource "aws_eks_access_entry" "pipeline" {
  for_each = local.pipeline_access

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = data.aws_iam_role.pipeline[each.key].arn
}

resource "aws_eks_access_policy_association" "pipeline" {
  for_each = local.pipeline_access

  cluster_name  = aws_eks_cluster.this.name
  principal_arn = aws_eks_access_entry.pipeline[each.key].principal_arn
  policy_arn    = "arn:aws:eks::aws:cluster-access-policy/${each.value}"

  access_scope {
    type = "cluster"
  }
}

resource "kubernetes_namespace_v1" "store" {
  metadata {
    name = var.namespace
  }

  # Access must exist before this is created, and still exist while it is destroyed.
  depends_on = [
    aws_eks_access_policy_association.pipeline,
    aws_eks_access_policy_association.admin,
  ]
}
