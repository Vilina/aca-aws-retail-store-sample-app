# The load balancer is created by the cluster, so the deploy workflow points the domain at it.
# The hosted zone is shared with other projects: the role may change only the store's own record.
data "aws_route53_zone" "this" {
  name = join(".", slice(split(".", var.domain_name), 1, length(split(".", var.domain_name))))
}

data "aws_iam_policy_document" "deploy_dns" {
  statement {
    actions   = ["route53:ChangeResourceRecordSets"]
    resources = [data.aws_route53_zone.this.arn]

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsNormalizedRecordNames"
      values   = [var.domain_name]
    }

    condition {
      test     = "ForAllValues:StringEquals"
      variable = "route53:ChangeResourceRecordSetsRecordTypes"
      values   = ["A"]
    }
  }

  # Neither can be limited to one resource.
  statement {
    actions   = ["route53:ListHostedZonesByName", "elasticloadbalancing:DescribeLoadBalancers"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "deploy_dns" {
  name   = "dns"
  role   = data.aws_iam_role.deploy.name
  policy = data.aws_iam_policy_document.deploy_dns.json
}
