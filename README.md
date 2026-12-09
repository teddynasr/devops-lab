# DevOps Lab

A local, production-oriented DevOps lab built around [Google Online Boutique](https://github.com/GoogleCloudPlatform/microservices-demo).

## Architecture

```mermaid
flowchart TB
    LG["Load Generator<br/>Locust"]
    FE["Frontend<br/>:8080"]

    subgraph APP["Online Boutique — Microservices"]
        AD["Ad Service"]
        CART["Cart Service"]
        CHECK["Checkout Service"]
        CUR["Currency Service"]
        EMAIL["Email Service"]
        PAY["Payment Service"]
        PROD["Product Catalog"]
        REC["Recommendation"]
        SHIP["Shipping Service"]
    end

    REDIS[("Redis")]

    LG --> FE
    FE --> AD
    FE --> CART
    FE --> CHECK
    FE --> CUR
    FE --> PROD
    FE --> REC
    FE --> SHIP
    CART --> REDIS
    REC --> PROD
    CHECK --> PROD
    CHECK --> SHIP
    CHECK --> PAY
    CHECK --> EMAIL
    CHECK --> CUR
    CHECK --> CART
```

## Stack & Roadmap

| Technology | Purpose |
|---|---|
| Docker Compose | Local containers and networking |
| Kubernetes (K3d/K3s) | Container orchestration |
| Helm | Kubernetes deployments |
| **Secrets Management & Workload Identity** (HashiCorp Vault, External Secrets Operator, Kubernetes ServiceAccounts) | Centralized secrets management, secret synchronization, and workload authentication |
| Terraform + Terragrunt | Infrastructure as Code |
| Headlamp | Kubernetes management |
| GitHub Actions + self-hosted runner | CI/CD automation |

## Target Deployment Flow

```mermaid
flowchart LR
    G["GitHub"] --> CI["GitHub Actions"]
    CI --> R["Self-hosted Runner"]
    R --> REG["Container Registry"]
    REG --> DEV["DEV"]
    DEV --> STG["STAGING"]
    STG -->|"Approval"| PROD["PROD"]
```

**Principle:** Build once, promote the same immutable image through each environment.

## Run Locally

Start the application:

```bash
docker compose up -d
```

Open [http://localhost:8080](http://localhost:8080).

Check running containers:

```bash
docker compose ps
```

Stop the application:

```bash
docker compose down
```