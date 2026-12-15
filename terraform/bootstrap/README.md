# Bootstrap stack

Resources the pipeline needs before it can run, and that must survive the nightly teardown of the main stack:

- S3 bucket for Terraform state (versioned, encrypted with its own KMS key, private, HTTPS only, native locking)
- ECR repositories, one per service
- GitHub OIDC provider and four CI roles (`plan`, `terraform`, `push`, `deploy`)
- ACM certificate for the store's domain, validated in the existing Route 53 zone

## Set up from scratch

Use this for a new account, or after the bootstrap stack has been destroyed. You need administrator credentials for the account that holds the hosted zone, Terraform 1.10 or newer, and the AWS CLI.

### 1. Fill in the settings

```bash
cd terraform/bootstrap
cp terraform.tfvars.example terraform.tfvars   # then fill in your values
cp backend.hcl.example backend.hcl             # then fill in your account ID
```

Skip the copies if you already have both files.

### 2. Apply without the remote backend

The state bucket does not exist yet, so Terraform first keeps the state on your laptop, creates the bucket, then moves the state into it.

```bash
rm -rf .terraform               # forget any earlier backend; this is only a cache
mv backend.tf backend.tf.off
terraform init
terraform apply
mv backend.tf.off backend.tf
terraform init -migrate-state -backend-config=backend.hcl
```

AWS can take a while to free the name of a deleted bucket. If creating it fails, try again later.

### 3. Set the GitHub repository variables

In **Settings → Secrets and variables → Actions → Variables**. After a rebuild in the same account they are already right.

Run `terraform output` in this folder to see the values the first four rows come from.

| Variable | Value |
|---|---|
| `AWS_REGION` | the region, such as `eu-central-1` |
| `AWS_PLAN_ROLE_ARN` | output `ci_role_arns`, entry `plan` |
| `AWS_TERRAFORM_ROLE_ARN` | output `ci_role_arns`, entry `terraform` |
| `AWS_PUSH_ROLE_ARN` | output `ci_role_arns`, entry `push` |
| `AWS_DEPLOY_ROLE_ARN` | output `ci_role_arns`, entry `deploy` |
| `TF_STATE_BUCKET` | output `state_bucket` |
| `DOMAIN_NAME` | the same address as `domain_name` in `terraform.tfvars` |
| `ADMIN_PRINCIPAL_ARNS` | a JSON list of the IAM users or roles that get cluster admin |

`ci_role_arns` is one output holding four ARNs, one for each role, so each variable takes a different entry from it.

### 4. Update the values written in files

A new certificate has a new ARN. Get it with `terraform output certificate_arn`, put it in [deploy/k8s/ingressclass.yaml](../../deploy/k8s/ingressclass.yaml), and merge to `main`.

In a different account or region, also change the image repository in each file in [deploy/values](../../deploy/values). Use `terraform output ecr_repository_urls`. That merge starts `App: deploy`, which fails until the next two steps are done.

### 5. Build the cluster

The merge in step 4 starts the `Terraform` workflow. Wait until it is green, or start it by hand with **Run workflow**.

### 6. Build the images and deploy

The new ECR repositories are empty, and `App: images` has no manual start. Do one of these:

- open the last `App: images` run on `main` and choose **Re-run all jobs** (possible for 30 days after the original run)
- merge a change under `src/`

`App: deploy` starts when the images are pushed, and points the domain at the load balancer.

## Later changes to this stack

```bash
terraform init -backend-config=backend.hcl
terraform apply
```

State is stored under `bootstrap/terraform.tfstate`.

**Final teardown:** destroy the main stack first, then run [scripts/destroy-bootstrap.sh](../../scripts/destroy-bootstrap.sh) from a laptop. It checks that the main stack is gone, asks for confirmation, moves the state to local and destroys everything here.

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
