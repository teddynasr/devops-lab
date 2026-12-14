# DevOps Lab

A local, production-oriented DevOps lab built around [Google Online Boutique](https://github.com/GoogleCloudPlatform/microservices-demo). The project brings together a local Kubernetes cluster, reusable infrastructure-as-code modules, Helm-based application delivery, Vault-backed secrets management, Kubernetes RBAC, cluster visibility, and GitHub Actions CI/CD using Kubernetes-managed ephemeral runners.

## Architecture

### Platform architecture

The lab runs on a local K3d cluster using the Kubernetes context `k3d-devops-lab`. Terraform modules provide the reusable building blocks, while Terragrunt composes them into cluster, platform, and application units with explicit dependencies.

```mermaid
flowchart TB
    DEV["Developer"]
    GH["GitHub repository"]

    subgraph LOCAL["Local machine"]
        TG["Terragrunt"]
        TF["Terraform modules"]
        K3D["K3d Kubernetes cluster<br/>k3d-devops-lab"]

        TG --> TF
        TF -->|"Kubernetes / Helm providers"| K3D

        subgraph CLUSTER["Kubernetes cluster"]
            subgraph PLATFORM["Platform namespaces"]
                subgraph VAULTNS["vault"]
                    VAULT["HashiCorp Vault<br/>KV secrets + Kubernetes auth"]
                end

                subgraph ESONS["external-secrets"]
                    ESO["External Secrets Operator"]
                end

                subgraph ARCSYS["arc-systems"]
                    ARCC["Actions Runner Controller<br/>controller + listener"]
                end

                subgraph ARCRUN["arc-runners"]
                    STOREARC["Vault SecretStore / ExternalSecret"]
                    ARCR["ARC runner scale set"]
                    RUNNER["Ephemeral runner pod"]
                    SAARC["Runner ServiceAccount"]
                    STOREARC --> ARCR
                    ARCR --> RUNNER
                end

                subgraph HEADNS["headlamp"]
                    HEAD["Headlamp UI"]
                end

                subgraph PRODSECRETS["prod — secret resources"]
                    STOREPROD["Vault SecretStore / ExternalSecret"]
                    PGSECRET["PostgreSQL Kubernetes Secret"]
                end

                VAULT <-->|"Kubernetes auth"| ESO
                ESO --> STOREARC
                ESO --> STOREPROD
                STOREARC -->|"GitHub App credentials"| ARCR
                STOREPROD --> PGSECRET
                SAARC -.->|"Workload identity"| VAULT
                ARCC -->|"manages scale set"| ARCR
            end

            subgraph ENVS["Application namespaces"]
                DEVNS["dev"]
                STGNS["staging"]
                PRODNS["prod"]
            end

            RUNNER -->|"namespace-scoped RBAC"| DEVNS
            RUNNER -->|"namespace-scoped RBAC"| STGNS
            RUNNER -->|"namespace-scoped RBAC"| PRODNS
        end

        HEAD -.->|"Cluster management"| K3D
    end

    DEV --> GH
    GH -->|"GitHub Actions jobs"| ARCC
```

### Kubernetes namespaces

Terraform/Terragrunt manages the following eight namespaces:

| Namespace | Responsibility |
|---|---|
| `dev` | Online Boutique development deployment |
| `staging` | Online Boutique staging deployment |
| `prod` | Online Boutique production deployment and PostgreSQL secret synchronization |
| `vault` | HashiCorp Vault server and secrets backend |
| `external-secrets` | External Secrets Operator |
| `headlamp` | Headlamp Kubernetes web UI |
| `arc-systems` | Actions Runner Controller, including its controller and listener |
| `arc-runners` | ARC runner scale set, runner ServiceAccount, and ephemeral runner resources |

The lab also installs a dedicated RBAC Helm release into `kube-system`. It creates namespace-scoped `Role` and `RoleBinding` resources in `dev`, `staging`, and `prod`, granting the ARC runner ServiceAccount the permissions needed for Helm-managed application resources.

## Infrastructure as Code

Terraform is organized into reusable modules:

| Module | Responsibility |
|---|---|
| `kubernetes-namespaces` | Creates the eight lab namespaces |
| `helm-release` | Installs and manages Helm chart releases |
| `kubernetes-manifests` | Applies Kubernetes YAML manifests through the Kubernetes provider |

Terragrunt organizes these modules into independent units:

- `terragrunt/cluster` — namespace provisioning.
- `terragrunt/platform` — Vault, External Secrets Operator, supporting secret resources, Headlamp, ARC controller, ARC runner scale set, and runner RBAC.
- `terragrunt/environments` — Online Boutique Helm releases for DEV, STAGING, and PROD.

Each unit uses the shared `terragrunt/root.hcl` configuration and a local Terraform state file under its own unit directory. Dependencies ensure the cluster exists before platform and application releases are applied.

## Secrets management and workload identity

HashiCorp Vault is deployed in the `vault` namespace with integrated Raft storage and a persistent volume. External Secrets Operator runs in `external-secrets` and uses Kubernetes authentication to access Vault.

Two separate secret-consumption paths are configured:

1. **Production PostgreSQL credentials** — a `SecretStore` and `ExternalSecret` in `prod` synchronize the PostgreSQL connection properties from Vault into the Kubernetes Secret consumed by the PostgreSQL StatefulSet.
2. **ARC GitHub App credentials** — a separate `SecretStore` and `ExternalSecret` in `arc-runners` synchronize the GitHub App credentials into the Kubernetes Secret referenced by the ARC runner scale set.

Dedicated Kubernetes ServiceAccounts and Vault Kubernetes-auth roles are used for the production and ARC integrations. This separates the identities used by the two workloads instead of sharing one broad credential.

> Secret values and private keys are intentionally not stored in this README.

## Online Boutique application

The application is packaged as a custom Helm chart in `helm/`, based on the Google Online Boutique microservices demo. The chart uses the prebuilt application images from Google Artifact Registry at version `v0.10.7`; the current CI/CD workflow validates and deploys these images rather than building or publishing new images.

The chart manages:

- Online Boutique microservice Deployments and ClusterIP Services.
- A Redis cart workload with persistent storage.
- A PostgreSQL StatefulSet with persistent storage and a Kubernetes Secret for its credentials.
- Configurable resource requests and limits, environment variables, replica counts, and startup/readiness/liveness probes.

Environment-specific values are kept separately:

| Environment | Configuration |
|---|---|
| DEV | Default chart settings; one replica by default |
| STAGING | Frontend scaled to two replicas |
| PROD | Frontend scaled to three replicas; other application services scaled to two replicas; load generator set to zero replicas; PostgreSQL credentials supplied through the Vault/ESO-managed Secret |

The repository also contains earlier Docker Compose and plain Kubernetes manifest implementations under `archive/`. These are retained as historical learning artifacts; the current Kubernetes application deployment is based on the Helm chart.

## CI/CD and GitHub Actions Runner Controller

GitHub Actions workflows use the runner scale set label `devops-lab-runners`. Actions Runner Controller (ARC) is installed through Helm:

- The ARC controller and listener run in `arc-systems`.
- The runner scale set is installed in `arc-runners`.
- Runner pods are ephemeral and are created to execute GitHub Actions jobs.
- The scale set is configured with `maxRunners: 1`.
- The runner ServiceAccount receives namespace-scoped deployment permissions through the dedicated RBAC chart.

### Deployment workflow

The `.github/workflows/deploy.yml` workflow runs on pushes to `main` and can also be started manually.

```mermaid
flowchart TD
    G["Push to main<br/>or manual dispatch"] --> GA["GitHub Actions"]
    GA --> V["Validate Helm chart"]
    V --> L["helm lint"]
    L --> T["Render DEV, STAGING,<br/>and PROD templates"]
    T --> D["Deploy to DEV"]
    D --> S["Deploy to STAGING"]
    S --> P["Deploy to PROD<br/>GitHub environment: production"]

    GA -. "Jobs target devops-lab-runners" .-> LISTENER["ARC listener<br/>arc-systems"]
    LISTENER --> SCALE["Runner scale set<br/>arc-runners"]
    SCALE --> POD["Ephemeral self-hosted runner"]
    POD -. "Executes workflow jobs" .-> V
    POD -.-> D
    POD -.-> S
    POD -.-> P
```

The deployment stages are sequential:

1. **Validate Helm chart** — run `helm lint` and render the chart using the DEV, STAGING, and PROD values files.
2. **Deploy to DEV** — run `helm upgrade --install` against the `dev` namespace.
3. **Deploy to STAGING** — runs only after DEV succeeds and deploys to `staging`.
4. **Deploy to PROD** — runs only after STAGING succeeds and targets the GitHub `production` environment. Any required approval depends on the protection rules configured for that GitHub environment.

The workflow uses `--wait`, `--atomic`, and a five-minute Helm timeout for each environment deployment.

### Runner test workflows

Two additional manually triggered workflows are included:

- `runner-test.yml` — verifies that a job can execute on the self-hosted runner and prints runner identity information.
- `sequential-test.yml` — runs two dependent jobs sequentially against the ARC runner scale set.

## Cluster management

Headlamp is deployed in the `headlamp` namespace through its Helm chart. Its configuration includes explicit container security settings, dropped Linux capabilities, a read-only root filesystem, a RuntimeDefault seccomp profile, and CPU/memory requests and limits.

## Repository layout

```text
.
├── .github/workflows/          # Deployment and ARC runner test workflows
├── archive/                    # Earlier Compose and plain Kubernetes manifests
├── github-actions/
│   ├── arc-controller/         # ARC controller Helm values
│   └── arc-runners/            # ARC runner scale-set Helm values
├── hashicorp/
│   ├── vault/                  # Vault Helm values
│   └── external-secrets/       # SecretStores, ExternalSecrets, ServiceAccounts
├── headlamp/                   # Headlamp Helm values
├── helm/
│   ├── environments/           # DEV, STAGING, and PROD values
│   ├── rbac/                   # Runner namespace-scoped RBAC chart
│   ├── templates/              # Application workload templates
│   └── deploy/                 # Manual Helm deployment scripts
├── terraform/
│   └── modules/                # Reusable Terraform modules
└── terragrunt/
    ├── cluster/                # Namespace provisioning
    ├── environments/           # Application releases per environment
    ├── platform/               # Vault, ESO, Headlamp, ARC, and RBAC
    └── root.hcl                # Shared Terragrunt configuration
```

## Technology stack

| Technology | Role |
|---|---|
| K3d / Kubernetes | Local cluster and workload orchestration |
| Terraform | Reusable infrastructure modules |
| Terragrunt | Infrastructure composition, dependencies, and per-unit state |
| Helm | Application, platform, and RBAC releases |
| HashiCorp Vault | Central secrets storage and Kubernetes authentication |
| External Secrets Operator | Vault-to-Kubernetes Secret synchronization |
| Kubernetes ServiceAccounts and RBAC | Workload identity and scoped deployment permissions |
| Actions Runner Controller | Kubernetes-managed GitHub Actions runner scale set |
| GitHub Actions | Helm validation and sequential environment deployment |
| Headlamp | Kubernetes web UI and cluster visibility |
| Docker Compose | Earlier local application workflow retained under `archive/` |
