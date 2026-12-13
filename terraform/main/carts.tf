# Cart storage. Key and index names must match what the cart service expects.
resource "aws_dynamodb_table" "carts" {
  name         = "${var.name}-carts"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "id"

  attribute {
    name = "id"
    type = "S"
  }

  attribute {
    name = "customerId"
    type = "S"
  }

  global_secondary_index {
    name            = "idx_global_customerId"
    projection_type = "ALL"

    key_schema {
      attribute_name = "customerId"
      key_type       = "HASH"
    }
  }
}

# Pod Identity: only the carts service account gets this role.
data "aws_iam_policy_document" "carts_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "carts" {
  name               = "${var.name}-carts"
  assume_role_policy = data.aws_iam_policy_document.carts_trust.json
}

data "aws_iam_policy_document" "carts" {
  statement {
    actions = [
      "dynamodb:GetItem",
      "dynamodb:PutItem",
      "dynamodb:UpdateItem",
      "dynamodb:DeleteItem",
    ]
    resources = [aws_dynamodb_table.carts.arn]
  }

  statement {
    actions   = ["dynamodb:Query"]
    resources = ["${aws_dynamodb_table.carts.arn}/index/idx_global_customerId"]
  }
}

resource "aws_iam_role_policy" "carts" {
  name   = "dynamodb"
  role   = aws_iam_role.carts.id
  policy = data.aws_iam_policy_document.carts.json
}

resource "aws_eks_pod_identity_association" "carts" {
  cluster_name    = aws_eks_cluster.this.name
  namespace       = var.namespace
  service_account = "carts"
  role_arn        = aws_iam_role.carts.arn
}
