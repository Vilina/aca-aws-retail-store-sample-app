# Main stack

Everything that is destroyed after a session. Apply `../bootstrap` first.

So far it creates the network: a VPC with two public and two private subnets, one NAT gateway (`enable_nat`), and VPC endpoints for ECR and S3. On top of it runs an EKS Auto Mode cluster with nodes in the private subnets.

The API endpoint is public as well as private, so that GitHub-hosted runners can deploy. Production would keep it private and run self-hosted runners in the VPC.

```bash
cd terraform/main
cp terraform.tfvars.example terraform.tfvars
cp backend.hcl.example backend.hcl            # fill in the bucket name
terraform init -backend-config=backend.hcl
terraform apply
```

After the apply, connect and create the namespace once (the `deploy` role cannot create it):

```bash
aws eks update-kubeconfig --region eu-central-1 --name retail-store
kubectl create namespace retail
```

```bash
terraform destroy   # the cluster, nodes, NAT gateway and endpoints are billed per hour
```
