# Main stack

Everything that is destroyed after a session. Apply `../bootstrap` first.

So far it creates the network: a VPC with two public and two private subnets, one NAT gateway (`enable_nat`), and VPC endpoints for ECR and S3.

```bash
cd terraform/main
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl            # fill in the bucket name
terraform init -backend-config=backend.hcl
terraform apply
```

```bash
terraform destroy   # the NAT gateway and interface endpoints are billed per hour
```
