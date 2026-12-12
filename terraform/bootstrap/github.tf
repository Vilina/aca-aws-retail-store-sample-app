locals {
  oidc_host = "token.actions.githubusercontent.com"

  # Who may assume each role: pull requests may only plan, everything else needs main.
  ci_subjects = {
    plan      = "${var.github_subject_prefix}:pull_request"
    terraform = "${var.github_subject_prefix}:ref:refs/heads/main"
    push      = "${var.github_subject_prefix}:ref:refs/heads/main"
    deploy    = "${var.github_subject_prefix}:ref:refs/heads/main"
  }
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://${local.oidc_host}"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "trust" {
  for_each = local.ci_subjects

  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = [each.value]
    }
  }
}

resource "aws_iam_role" "ci" {
  for_each = local.ci_subjects

  name               = "${var.name}-ci-${each.key}"
  assume_role_policy = data.aws_iam_policy_document.trust[each.key].json
}

# plan: read everything, decrypt the state, and write its lock file in the state bucket.
data "aws_iam_policy_document" "plan" {
  statement {
    actions   = ["s3:PutObject", "s3:DeleteObject"]
    resources = ["${aws_s3_bucket.state.arn}/*.tflock"]
  }

  # ReadOnlyAccess does not include these.
  statement {
    actions   = ["kms:Decrypt", "kms:GenerateDataKey"]
    resources = [aws_kms_key.state.arn]
  }
}

# push: log in to ECR, upload images and look up tags in the service repositories only.
data "aws_iam_policy_document" "push" {
  statement {
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
      "ecr:BatchGetImage", # Docker checks for the manifest before pushing it
      "ecr:DescribeImages",
    ]
    resources = [for repo in aws_ecr_repository.service : repo.arn]
  }
}

# deploy: fetch the cluster endpoint. In-cluster rights come from an EKS access entry in the main stack.
data "aws_iam_policy_document" "deploy" {
  statement {
    actions   = ["eks:DescribeCluster"]
    resources = ["arn:aws:eks:${var.region}:${data.aws_caller_identity.current.account_id}:cluster/${var.cluster_name}"]
  }
}

resource "aws_iam_role_policy" "ci" {
  for_each = {
    plan   = data.aws_iam_policy_document.plan.json
    push   = data.aws_iam_policy_document.push.json
    deploy = data.aws_iam_policy_document.deploy.json
  }

  name   = "inline"
  role   = aws_iam_role.ci[each.key].name
  policy = each.value
}

resource "aws_iam_role_policy_attachment" "ci" {
  for_each = {
    plan      = "arn:aws:iam::aws:policy/ReadOnlyAccess"
    terraform = "arn:aws:iam::aws:policy/AdministratorAccess"
  }

  role       = aws_iam_role.ci[each.key].name
  policy_arn = each.value
}
