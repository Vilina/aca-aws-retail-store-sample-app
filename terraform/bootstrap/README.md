# Bootstrap stack

Resources the pipeline needs before it can run, and that must survive the nightly teardown of the main stack:

- S3 bucket for Terraform state (versioned, encrypted with its own KMS key, private, HTTPS only, native locking)
- ECR repositories, one per service
- GitHub OIDC provider and four CI roles (`plan`, `terraform`, `push`, `deploy`)
- ACM certificate for the store's domain, validated in the existing Route 53 zone

## Apply (by hand)

Use credentials of an administrator in the account that holds the hosted zone. State lives in the bucket this stack creates, under `bootstrap/terraform.tfstate`.

```bash
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars   # then fill in your values
cp backend.hcl.example backend.hcl             # then fill in the bucket name
terraform init -backend-config=backend.hcl
terraform apply
```

**First apply in a new account:** the bucket does not exist yet. Move `backend.tf` aside, run `terraform init` and `terraform apply`, restore the file, then run `terraform init -migrate-state -backend-config=backend.hcl`.

**Final teardown:** remove `backend.tf` and run `terraform init -migrate-state` to bring the state back to local before destroying the bucket.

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
