# The orders service publishes an event here for each new order.
resource "aws_sqs_queue" "orders" {
  name                    = "${var.name}-orders"
  sqs_managed_sse_enabled = true
}

# Pod Identity: only the orders service account gets this role.
resource "aws_iam_role" "orders" {
  name               = "${var.name}-orders"
  assume_role_policy = data.aws_iam_policy_document.pod_trust.json
}

data "aws_iam_policy_document" "orders" {
  statement {
    actions = [
      "sqs:GetQueueUrl",
      "sqs:SendMessage",
    ]
    resources = [aws_sqs_queue.orders.arn]
  }
}

resource "aws_iam_role_policy" "orders" {
  name   = "sqs"
  role   = aws_iam_role.orders.id
  policy = data.aws_iam_policy_document.orders.json
}

resource "aws_eks_pod_identity_association" "orders" {
  cluster_name    = aws_eks_cluster.this.name
  namespace       = var.namespace
  service_account = "orders"
  role_arn        = aws_iam_role.orders.arn
}
