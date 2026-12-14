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

# Order database, set up like the catalog's (catalog.tf).
resource "aws_db_subnet_group" "orders" {
  name       = "${var.name}-orders"
  subnet_ids = aws_subnet.private[*].id
}

resource "aws_security_group" "orders_db" {
  name        = "${var.name}-orders-db"
  description = "PostgreSQL from the cluster only"
  vpc_id      = aws_vpc.this.id
}

resource "aws_vpc_security_group_ingress_rule" "orders_db" {
  security_group_id            = aws_security_group.orders_db.id
  referenced_security_group_id = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
}

resource "aws_db_instance" "orders" {
  identifier     = "${var.name}-orders"
  engine         = "postgres"
  engine_version = "17"
  instance_class = "db.t4g.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                       = "orders"
  username                      = "orders"
  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.catalog.arn

  db_subnet_group_name   = aws_db_subnet_group.orders.name
  vpc_security_group_ids = [aws_security_group.orders_db.id]
  publicly_accessible    = false

  skip_final_snapshot = true
}

data "aws_iam_policy_document" "deploy_orders_db" {
  statement {
    actions   = ["rds:DescribeDBInstances"]
    resources = [aws_db_instance.orders.arn]
  }

  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_db_instance.orders.master_user_secret[0].secret_arn]
  }

  statement {
    actions   = ["kms:Decrypt"]
    resources = [aws_kms_key.catalog.arn]
  }
}

resource "aws_iam_role_policy" "deploy_orders_db" {
  name   = "orders-db"
  role   = data.aws_iam_role.deploy.name
  policy = data.aws_iam_policy_document.deploy_orders_db.json
}
