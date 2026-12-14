# Main stack

Everything that is destroyed after a session. Apply `../bootstrap` first.

So far it creates the network: a VPC with two public and two private subnets, one NAT gateway (`enable_nat`), and VPC endpoints for ECR and S3. On top of it runs an EKS Auto Mode cluster with nodes in the private subnets. Carts are stored in a DynamoDB table, which only the `carts` service account may use, through EKS Pod Identity. Order events go to an SQS queue that the `orders` service account may send to. The catalog is in RDS MySQL in the private subnets; RDS keeps its password in Secrets Manager under our own KMS key, and rotates it every 7 days, after which `App: deploy` must run again. Orders are in RDS PostgreSQL, set up the same way.

The API endpoint is public as well as private, so that GitHub-hosted runners can deploy. Production would keep it private and run self-hosted runners in the VPC.

## Apply

The `Terraform` workflow plans this stack on pull requests and applies it on merge to `main`. To apply without a change, for example after a destroy, use **Run workflow** on `main` in the Actions tab. It reads these repository variables: `AWS_REGION`, `AWS_PLAN_ROLE_ARN`, `AWS_TERRAFORM_ROLE_ARN`, `TF_STATE_BUCKET`, `ADMIN_PRINCIPAL_ARNS` and `DOMAIN_NAME`.

To run it from a laptop instead:

```bash
cd terraform/main
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl            # fill in the bucket name
terraform init -backend-config=backend.hcl
terraform apply
```

## Use the cluster

Cluster admins are listed in `admin_principal_arns`. Terraform creates the `retail` namespace, because the `deploy` role cannot. After the apply, connect with:

```bash
aws eks update-kubeconfig --region eu-central-1 --name retail-store
```

After the apply, the workflow also creates the `alb` IngressClass from `deploy/k8s`.

## Deploy the services

The `App: deploy` workflow installs the five Helm charts with the values in `deploy/values`. It runs after the `App: images` workflow has pushed new images to ECR, when the values change, or from **Run workflow** (use that after a rebuild). It needs the `AWS_DEPLOY_ROLE_ARN` repository variable.

**TODO:** one merge that changes both `src/` and `deploy/values/` starts a deploy before the new images exist, so that run fails. The run after the build succeeds. Fix by skipping the first run, or by moving build and deploy into one parent workflow.

## Tear down

Run the `Terraform: destroy` workflow on `main` from the Actions tab and type `destroy` to confirm. It uninstalls the services first, so that their load balancer is deleted, and then destroys this stack. The cluster, nodes, NAT gateway and endpoints are billed per hour.

To bring it back, run `Terraform`, then `App: deploy`.
