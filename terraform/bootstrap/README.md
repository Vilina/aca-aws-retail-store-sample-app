# Bootstrap stack

Resources the pipeline needs before it can run, and that must survive the nightly teardown of the main stack:

- S3 bucket for Terraform state (versioned, encrypted with its own KMS key, private, HTTPS only, native locking)
- ECR repositories, one per service
- GitHub OIDC provider and four CI roles (`plan`, `terraform`, `push`, `deploy`)
- ACM certificate for the store's domain, validated in the existing Route 53 zone

## Apply (once, by hand)

Use credentials of an administrator in the account that holds the hosted zone.

```bash
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars   # then fill in your values
terraform init
terraform apply
```

This stack keeps its state in a local file (gitignored). Back it up, or migrate it into the new bucket with `terraform init -migrate-state` after adding an `s3` backend block.

## Use from the main stack

```hcl
terraform {
  backend "s3" {
    bucket       = "<state_bucket output>"
    key          = "main/terraform.tfstate"
    region       = "eu-central-1"
    use_lockfile = true
  }
}
```

The workflow's role ARNs come from the `ci_role_arns` output.
