![Banner](./docs/images/banner.png)

<div align="center">
  <div align="center">

[![Stars](https://img.shields.io/github/stars/aws-containers/retail-store-sample-app)](Stars)
![GitHub License](https://img.shields.io/github/license/aws-containers/retail-store-sample-app?color=green)
![Dynamic JSON Badge](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fraw.githubusercontent.com%2Faws-containers%2Fretail-store-sample-app%2Frefs%2Fheads%2Fmain%2F.release-please-manifest.json&query=%24%5B%22.%22%5D&label=release)
![GitHub Release Date](https://img.shields.io/github/release-date/aws-containers/retail-store-sample-app)

  </div>

  <strong>
  <h2>AWS Containers Retail Sample</h2>
  </strong>
</div>

This is a sample application designed to illustrate various concepts related to containers on AWS. It presents a sample retail store application including a product catalog, shopping cart and checkout.

It provides:

- A demo store-front application with themes, pages to show container and application topology information, generative AI chat bot and utility functions for experimentation and demos.
- An optional distributed component architecture using various languages and frameworks
- A variety of different persistence backends for the various components like MariaDB (or MySQL), DynamoDB and Redis
- The ability to run in different container orchestration technologies like Docker Compose, Kubernetes etc.
- Pre-built container images for both x86-64 and ARM64 CPU architectures
- All components instrumented for Prometheus metrics and OpenTelemetry OTLP tracing
- Support for Istio on Kubernetes
- Load generator which exercises all of the infrastructure

See the [features documentation](./docs/features.md) for more information.

**This project is intended for educational purposes only and not for production use**

![Screenshot](/docs/images/screenshot.png)

## Application Architecture

The application has been deliberately over-engineered to generate multiple de-coupled components. These components generally have different infrastructure dependencies, and may support multiple "backends" (example: Carts service supports MongoDB or DynamoDB).

![Architecture](/docs/images/architecture.png)

| Component                  | Language | Container Image                                                             | Helm Chart                                                                        | Description                             |
| -------------------------- | -------- | --------------------------------------------------------------------------- | --------------------------------------------------------------------------------- | --------------------------------------- |
| [UI](./src/ui/)            | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-ui)       | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-ui-chart)       | Store user interface                    |
| [Catalog](./src/catalog/)  | Go       | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-catalog)  | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-catalog-chart)  | Product catalog API                     |
| [Cart](./src/cart/)        | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-cart)     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-cart-chart)     | User shopping carts API                 |
| [Orders](./src/orders)     | Java     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-orders)   | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-orders-chart)   | User orders API                         |
| [Checkout](./src/checkout) | Node     | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-checkout) | [Link](https://gallery.ecr.aws/aws-containers/retail-store-sample-checkout-chart) | API to orchestrate the checkout process |

## Quickstart

The following sections provide quickstart instructions for various platforms.

### Docker

This deployment method will run the application as a single container on your local machine using `docker`.

Pre-requisites:

- Docker installed locally

Run the container:

```
docker run -it --rm -p 8888:8080 public.ecr.aws/aws-containers/retail-store-sample-ui:1.0.0
```

Open the frontend in a browser window:

```
http://localhost:8888
```

To stop the container in `docker` use Ctrl+C.

### Docker Compose

This deployment method will run the application on your local machine using `docker-compose`.

Pre-requisites:

- Docker installed locally

Download the latest Docker Compose file and use `docker compose` to run the application containers:

```
wget https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/docker-compose.yaml

DB_PASSWORD='<some password>' docker compose --file docker-compose.yaml up
```

Open the frontend in a browser window:

```
http://localhost:8888
```

To stop the containers in `docker compose` use Ctrl+C. To delete all the containers and related resources run:

```
docker compose -f docker-compose.yaml down
```

### Kubernetes

This deployment method will run the application in an existing Kubernetes cluster.

Pre-requisites:

- Kubernetes cluster
- `kubectl` installed locally

Use `kubectl` to run the application:

```
kubectl apply -f https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
kubectl wait --for=condition=available deployments --all
```

Get the URL for the frontend load balancer like so:

```
kubectl get svc ui
```

To remove the application use `kubectl` again:

```
kubectl delete -f https://github.com/aws-containers/retail-store-sample-app/releases/latest/download/kubernetes.yaml
```

## Security

See [CONTRIBUTING](CONTRIBUTING.md#security-issue-notifications) for more information.

## License

This project is licensed under the MIT-0 License.

This package depends on and may incorporate or retrieve a number of third-party
software packages (such as open source packages) at install-time or build-time
or run-time ("External Dependencies"). The External Dependencies are subject to
license terms that you must accept in order to use this package. If you do not
accept all of the applicable license terms, you should not use this package. We
recommend that you consult your company’s open source approval policy before
proceeding.

Provided below is a list of External Dependencies and the applicable license
identification as indicated by the documentation associated with the External
Dependencies as of Amazon's most recent review.

THIS INFORMATION IS PROVIDED FOR CONVENIENCE ONLY. AMAZON DOES NOT PROMISE THAT
THE LIST OR THE APPLICABLE TERMS AND CONDITIONS ARE COMPLETE, ACCURATE, OR
UP-TO-DATE, AND AMAZON WILL HAVE NO LIABILITY FOR ANY INACCURACIES. YOU SHOULD
CONSULT THE DOWNLOAD SITES FOR THE EXTERNAL DEPENDENCIES FOR THE MOST COMPLETE
AND UP-TO-DATE LICENSING INFORMATION.

YOUR USE OF THE EXTERNAL DEPENDENCIES IS AT YOUR SOLE RISK. IN NO EVENT WILL
AMAZON BE LIABLE FOR ANY DAMAGES, INCLUDING WITHOUT LIMITATION ANY DIRECT,
INDIRECT, CONSEQUENTIAL, SPECIAL, INCIDENTAL, OR PUNITIVE DAMAGES (INCLUDING
FOR ANY LOSS OF GOODWILL, BUSINESS INTERRUPTION, LOST PROFITS OR DATA, OR
COMPUTER FAILURE OR MALFUNCTION) ARISING FROM OR RELATING TO THE EXTERNAL
DEPENDENCIES, HOWEVER CAUSED AND REGARDLESS OF THE THEORY OF LIABILITY, EVEN
IF AMAZON HAS BEEN ADVISED OF THE POSSIBILITY OF SUCH DAMAGES. THESE LIMITATIONS
AND DISCLAIMERS APPLY EXCEPT TO THE EXTENT PROHIBITED BY APPLICABLE LAW.

MariaDB Community License - [LICENSE](https://mariadb.com/kb/en/mariadb-licenses/)
MySQL Community Edition - [LICENSE](https://github.com/mysql/mysql-server/blob/8.0/LICENSE)

## Implementation details

This fork deploys the retail store to AWS on Amazon EKS, with its own Terraform and GitHub Actions pipeline. The sections below describe the design; the status of each part is tracked in the pull requests.

### Runtime architecture

![Runtime architecture](docs/images/aws-runtime-architecture.svg)

The load balancer sits in public subnets. All nodes, services and data stores sit in private subnets across two or three availability zones. The services reach AWS APIs through VPC endpoints, and a NAT gateway can be switched on with the `enable_nat` variable if a dependency needs the internet.

### Pipeline and Terraform stacks

![Pipeline and Terraform stacks](docs/images/aws-pipeline-and-stacks.svg)

Terraform is split into two stacks, each with its own state:

| Stack                | Contents                                                       | Lifecycle                       |
| -------------------- | -------------------------------------------------------------- | ------------------------------- |
| `terraform/bootstrap` | S3 state bucket, GitHub OIDC provider, CI roles, ECR repositories | Applied once by hand, kept      |
| `terraform/main`      | VPC, endpoints, EKS, databases, queues, pod roles               | Applied by the pipeline, destroyed after each session |

### Design decisions

| Decision      | Choice                                   | Reason and trade-off                                                                                      |
| ------------- | ---------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Orchestrator  | EKS with Auto Mode                       | AWS manages nodes, the load balancer controller and pod identity. Less to operate, less node-level detail shown. |
| Replicas      | Fixed, no autoscaling                    | Keeps the first version simple. Pod and node autoscaling are possible extensions.                         |
| Egress        | VPC endpoints, optional single NAT       | Keeps traffic inside AWS. One NAT is a single point of failure, which is acceptable for a short-lived lab. |
| Catalog data  | RDS MySQL                                | Simpler and cheaper than Aurora for a small catalog.                                                      |
| Orders data   | RDS PostgreSQL                           | Standard managed PostgreSQL.                                                                              |
| Checkout data | ElastiCache (Redis)                      | Managed Redis for checkout state.                                                                         |
| Carts data    | DynamoDB                                 | The only persistent backend the carts service supports, and it needs no password.                         |
| Messaging     | SQS                                      | Supported by the orders service. Serverless, IAM-authenticated, and avoids a slow, costly broker.        |
| Chat bot      | Amazon Bedrock (optional)                | Reachable over a VPC endpoint, so it needs no internet access.                                            |

### IAM

| Identity                       | Role             | Allowed                                        |
| ------------------------------ | ---------------- | ---------------------------------------------- |
| GitHub Actions (pull requests) | `ci-plan`        | Read-only, for `terraform plan`                |
| GitHub Actions (`main` only)   | `ci-terraform`   | Create and change infrastructure               |
| GitHub Actions (`main` only)   | `ci-push`        | Push images to ECR                             |
| GitHub Actions (`main` only)   | `ci-deploy`      | Deploy workloads to the cluster                |
| EKS nodes                      | Node role        | Pull images from ECR                           |
| Carts pod                      | Pod identity     | Read and write one DynamoDB table              |
| Orders pod                     | Pod identity     | Send messages to one SQS queue                 |
| UI pod                         | Pod identity     | Invoke one Bedrock model (optional)            |

GitHub authenticates through OpenID Connect, so no AWS access keys are stored. Each role's trust policy matches the exact repository and branch with `StringEquals`. Catalog and checkout need no AWS role.
