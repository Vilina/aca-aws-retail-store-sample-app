# My work: the retail store on AWS

This repository is a fork of [aws-containers/retail-store-sample-app](https://github.com/aws-containers/retail-store-sample-app). This section describes what I did for my cloud engineering and DevOps course project. Everything after [Original project README](#original-project-readme) comes from the original repository.

## What is mine and what is not

| Part | From |
|---|---|
| The five services, their Dockerfiles and Helm charts (`src/`) | original repository |
| `terraform/bootstrap`, `terraform/main` | mine, replacing the original `terraform/` |
| `.github/workflows` | mine, replacing the original pipelines |
| `deploy/` (Helm values, IngressClass) | mine |
| Small fixes in `src/` (listed below) | mine |

Fixes to the original code:

- **checkout chart:** the `orders` address was only set when Redis was used, so checkout silently used a mock.
- **orders chart:** the SQS queue name was never passed to the service.
- **catalog:** the MySQL connection now uses TLS, which RDS MySQL 8.4 requires.
- **catalog:** a `$` in the database password was treated as a variable reference and removed, so the login failed with some generated passwords ([#27](https://github.com/Vilina/aca-aws-retail-store-sample-app/pull/27)).

## The running store

The store is served over HTTPS on my own domain, [retail.vilina.c-loud.am](https://retail.vilina.c-loud.am). It is destroyed between sessions to save cost, so the address may not answer.

![Home page](docs/images/store-home.png)

The topology page shows which backend each service uses: RDS MySQL, DynamoDB, RDS PostgreSQL and SQS. `checkout` is still in memory.

![Topology page](docs/images/store-topology.png)

Catalog, cart and the three checkout steps:

![Catalog, cart and checkout pages](docs/images/store-pages.png)

## Architecture

![Runtime architecture](docs/images/aws-runtime-architecture.svg)

| Service | Data and messaging on AWS |
|---|---|
| `ui` | none; behind the Application Load Balancer |
| `catalog` | RDS MySQL |
| `carts` | DynamoDB |
| `orders` | RDS PostgreSQL, and order events to SQS |
| `checkout` | in memory |

**Why EKS:** the repository already provides a Helm chart for each service, and I wanted to learn Kubernetes. EKS Auto Mode manages the nodes and the load balancer for me. ECS would have been simpler and cheaper, but would not have used the charts.

## Pipelines and infrastructure

![Pipelines and Terraform stacks](docs/images/aws-pipeline-and-stacks.svg)

| Workflow | What it does |
|---|---|
| `Terraform` | plans `terraform/main` on pull requests, applies it on `main`, then sets up the IngressClass |
| `App: images` | builds the images on pull requests, pushes them to ECR on `main` |
| `App: deploy` | creates the database secrets, installs the Helm charts, points the domain at the load balancer |
| `Terraform: destroy` | uninstalls the services and destroys `terraform/main`, by hand only |

To run it from scratch:

1. Apply `terraform/bootstrap` once, from a laptop.
2. Merging a change in `src/` runs `App: images`, which pushes the images to ECR. They are kept when the rest is destroyed.
3. Run `Terraform` and wait for it to finish.
4. Run `App: deploy`.

- [terraform/bootstrap](terraform/bootstrap/README.md): how to set up the parts that are kept.
- [terraform/main](terraform/main/README.md): how to deploy, use and destroy the rest.

## IAM and security

| Identity | Allowed |
|---|---|
| `ci-plan` (pull requests) | read only |
| `ci-terraform` (`main` only) | administrator, to build the infrastructure |
| `ci-push` (`main` only) | push images to the project's ECR repositories |
| `ci-deploy` (`main` only) | edit the `retail` namespace, read the two database secrets, change the store's DNS record |
| `carts` pod | items of one DynamoDB table |
| `orders` pod | send to one SQS queue |
| EKS nodes | join the cluster, pull images |

- GitHub uses OpenID Connect, so no AWS access keys are stored.
- Pods get their permissions through EKS Pod Identity.
- RDS generates the database passwords and keeps them in Secrets Manager under a KMS key.
- Nodes and databases are in private subnets.

## What I would improve

- Block the original `ui` test pages under `/utility`. They are public and can crash the service or put load on it.
- Move `checkout` to ElastiCache; it is still in memory.
- Add a consumer for the order queue; nothing reads it yet.
- Sync database passwords automatically (External Secrets Operator). RDS rotates them every 7 days, and today that needs a redeploy.
- Use a NAT gateway per zone and Multi-AZ databases.
- Keep the cluster and the objects inside it in separate Terraform states.
- Replace `AdministratorAccess` on the Terraform role, and require approval before an apply.
- A merge that changes both `src/` and `deploy/` can start a deploy before its images are pushed.

---

# Original project README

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
