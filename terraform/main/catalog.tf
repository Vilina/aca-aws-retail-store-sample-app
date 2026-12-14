# Product catalog database. RDS generates the password and keeps it in Secrets Manager,
# encrypted with our own key, so it is never in Git or in the Terraform state.
# The orders database uses the same key.
resource "aws_kms_key" "catalog" {
  description             = "Database passwords"
  enable_key_rotation     = true
  deletion_window_in_days = 7
}

resource "aws_kms_alias" "catalog" {
  name          = "alias/${var.name}-db"
  target_key_id = aws_kms_key.catalog.key_id
}

resource "aws_db_subnet_group" "catalog" {
  name       = "${var.name}-catalog"
  subnet_ids = aws_subnet.private[*].id
}

resource "aws_security_group" "catalog_db" {
  name        = "${var.name}-catalog-db"
  description = "MySQL from the cluster only"
  vpc_id      = aws_vpc.this.id
}

resource "aws_vpc_security_group_ingress_rule" "catalog_db" {
  security_group_id            = aws_security_group.catalog_db.id
  referenced_security_group_id = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
  ip_protocol                  = "tcp"
  from_port                    = 3306
  to_port                      = 3306
}

resource "aws_db_instance" "catalog" {
  identifier     = "${var.name}-catalog"
  engine         = "mysql"
  engine_version = "8.4"
  instance_class = "db.t4g.micro"

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                       = "catalog"
  username                      = "catalog"
  manage_master_user_password   = true
  master_user_secret_kms_key_id = aws_kms_key.catalog.arn

  db_subnet_group_name   = aws_db_subnet_group.catalog.name
  vpc_security_group_ids = [aws_security_group.catalog_db.id]
  publicly_accessible    = false

  # The data is sample products, recreated by the service on startup.
  skip_final_snapshot = true
}

# The deploy workflow copies the password into a Kubernetes Secret, and may read only this one.
data "aws_iam_policy_document" "deploy_catalog_db" {
  statement {
    actions   = ["rds:DescribeDBInstances"]
    resources = [aws_db_instance.catalog.arn]
  }

  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [aws_db_instance.catalog.master_user_secret[0].secret_arn]
  }

  statement {
    actions   = ["kms:Decrypt"]
    resources = [aws_kms_key.catalog.arn]
  }
}

resource "aws_iam_role_policy" "deploy_catalog_db" {
  name   = "catalog-db"
  role   = data.aws_iam_role.deploy.name
  policy = data.aws_iam_policy_document.deploy_catalog_db.json
}
