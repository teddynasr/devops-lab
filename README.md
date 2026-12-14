# DevOps Lab

A local, production-oriented DevOps lab built around [Google Online Boutique](https://github.com/GoogleCloudPlatform/microservices-demo). The project brings together a local Kubernetes cluster, reusable infrastructure-as-code modules, Helm-based application delivery, Vault-backed secrets management, Kubernetes RBAC, cluster visibility, and GitHub Actions CI/CD using Kubernetes-managed ephemeral runners.

## Architecture

### Platform architecture

The lab runs on a local K3d cluster using the Kubernetes context `k3d-devops-lab`. Terraform modules provide the reusable building blocks, while Terragrunt composes them into cluster, platform, and application units with explicit dependencies.

The following diagrams describe the architecture in separate sections. They are intentionally kept small and top-down to make the relationships easier to follow.

### 1. Application entry point

The application is accessed locally through `kubectl port-forward`. The Frontend Service is a Kubernetes ClusterIP Service; the lab does not currently use an Ingress or Gateway API.

```mermaid
flowchart TB
    A["User / Browser"]
    B["Local port-forward<br/>localhost:8080"]
    C["Frontend Service<br/>ClusterIP :8080"]
    D["Frontend Deployment<br/>Online Boutique"]

    A --> B --> C --> D
```

### 2. Online Boutique application

The Frontend communicates with the following application services:

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Product Catalog Service<br/>:3550"]

    A --> B
```

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Currency Service<br/>:7000"]

    A --> B
```

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Cart Service<br/>:7070"]
    C[("Redis Cart<br/>:6379")]

    A --> B --> C
```

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Recommendation Service<br/>:8080"]
    C["Product Catalog Service<br/>:3550"]

    A --> B --> C
```

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Shipping Service<br/>:50051"]

    A --> B
```

```mermaid
flowchart TB
    A["Frontend Deployment"]
    B["Checkout Service<br/>:5050"]

    A --> B
```

The Checkout Service is configured to communicate with:

- Product Catalog Service (`:3550`)
- Shipping Service (`:50051`)
- Currency Service (`:7000`)
- Cart Service (`:7070`)
- Payment Service (`:50051`)
- Email Service (`:8080`)

The Frontend also communicates with the Ad Service (`:9555`).

**Additional workloads:**

- **Load Generator** — generates application traffic against the Frontend. Its replica count is environment-dependent and is set to zero in PROD.
- **PostgreSQL** — deployed as a StatefulSet with persistent storage. The current Helm chart does not establish an application-service connection to this database.

The Frontend configuration also references a Shopping Assistant endpoint, but the current Helm chart does not define a corresponding Deployment or Service.

### 3. CI/CD deployment pipeline

The `.github/workflows/deploy.yml` workflow runs on pushes to `main` and can also be started manually.

```mermaid
flowchart TB
    A["Push to main<br/>or Manual Dispatch"]
    B["GitHub Actions"]
    C["Validate Helm Chart<br/>helm lint"]
    D["Render Helm Templates<br/>DEV · STAGING · PROD"]
    E["Deploy to DEV"]
    F["Deploy to STAGING"]
    G["Deploy to PROD<br/>GitHub environment: production"]

    A --> B --> C --> D --> E --> F --> G
```

The deployment stages are sequential:

1. **Validate Helm chart** — run `helm lint` and render the chart using the DEV, STAGING, and PROD values files.
2. **Deploy to DEV** — run `helm upgrade --install` against the `dev` namespace.
3. **Deploy to STAGING** — runs only after DEV succeeds and deploys to `staging`.
4. **Deploy to PROD** — runs only after STAGING succeeds and targets the GitHub `production` environment. Any required approval depends on the protection rules configured for that GitHub environment.

The workflow uses `--wait`, `--atomic`, and a five-minute Helm timeout for each environment deployment.

### 4. GitHub Actions Runner Controller

GitHub Actions jobs target the runner scale set label `devops-lab-runners`.

The ARC listener and controller are deployed in `arc-systems`. The runner scale set and ephemeral runner resources are deployed in `arc-runners`.

**Job assignment and runner coordination:**

```mermaid
flowchart TB
    A["GitHub Actions Job<br/>devops-lab-runners"]
    B["ARC Listener<br/>arc-systems"]
    C["Runner Scale Set<br/>arc-runners"]

    A --> B --> C
```

**Runner resource management:**

```mermaid
flowchart TB
    A["ARC Controller<br/>arc-systems"]
    B["Runner Scale Set<br/>arc-runners"]
    C["Ephemeral Runner Pod"]

    A -->|"Reconciles"| B
    B -->|"Creates runner"| C
```

The scale set is configured with `maxRunners: 1`. Runner pods are ephemeral and are created to execute GitHub Actions jobs.

**Runner permissions:**

```mermaid
flowchart TB
    A["Runner Pod"]
    B["Runner ServiceAccount"]
    C["RoleBinding in dev"]
    D["RoleBinding in staging"]
    E["RoleBinding in prod"]

    A --> B
    B --> C
    B --> D
    B --> E
```

The dedicated RBAC Helm release creates namespace-scoped Roles and RoleBindings in `dev`, `staging`, and `prod`. These grant the runner ServiceAccount the permissions required for Helm-managed application resources.

### 5. Secrets management

HashiCorp Vault stores secrets. External Secrets Operator (ESO) retrieves them from Vault and synchronizes them into Kubernetes Secrets.

**ARC GitHub App credentials:**

```mermaid
flowchart TB
    A["HashiCorp Vault"]
    B["SecretStore<br/>arc-runners"]
    C["ExternalSecret<br/>arc-runners"]
    D["Kubernetes Secret<br/>arc-github-auth"]
    E["ARC Runner Scale Set"]

    A --> B --> C --> D --> E
```

**Production PostgreSQL credentials:**

```mermaid
flowchart TB
    A["HashiCorp Vault"]
    B["SecretStore<br/>prod"]
    C["ExternalSecret<br/>prod"]
    D["Kubernetes Secret<br/>postgres-secret"]
    E["PostgreSQL StatefulSet"]

    A --> B --> C --> D --> E
```

External Secrets Operator runs in the `external-secrets` namespace and reconciles the ExternalSecret resources in the target namespaces.

The two integrations use separate Kubernetes ServiceAccounts and Vault Kubernetes-auth roles. This keeps the identities used for PostgreSQL and ARC credentials separate.

### 6. Cluster management

Headlamp provides a web interface for Kubernetes cluster visibility and management.

```mermaid
flowchart TB
    A["User"]
    B["Headlamp<br/>Namespace: headlamp"]
    C["Kubernetes API"]
    D["K3d Cluster"]

    A --> B --> C --> D
```

Headlamp is deployed through its Helm chart. Its configuration includes explicit container security settings, dropped Linux capabilities, a read-only root filesystem, a RuntimeDefault seccomp profile, and CPU/memory requests and limits.

### 7. Infrastructure as Code

Terragrunt organizes infrastructure provisioning into independent units. Each unit uses Terraform modules to manage resources through the Kubernetes and Helm providers.

**Cluster unit:**

```mermaid
flowchart TB
    A["Terragrunt"]
    B["Cluster Unit"]
    C["Terraform"]
    D["Kubernetes Namespaces Module"]
    E["Kubernetes API"]

    A --> B --> C --> D --> E
```

**Platform unit:**

```mermaid
flowchart TB
    A["Terragrunt"]
    B["Platform Unit"]
    C["Terraform"]
    D["Helm Release / Kubernetes Manifests Modules"]
    E["Kubernetes API"]

    A --> B --> C --> D --> E
```

**Environment units:**

```mermaid
flowchart TB
    A["Terragrunt"]
    B["Environment Units<br/>DEV · STAGING · PROD"]
    C["Terraform"]
    D["Helm Release Module"]
    E["Kubernetes API / Helm"]

    A --> B --> C --> D --> E
```

These are provisioning workflows, not runtime application flows. Terragrunt and Terraform run locally and manage the resources in the K3d cluster.

### 8. Kubernetes cluster namespaces

The lab uses eight Kubernetes namespaces:

```mermaid
flowchart TB
    A["K3d Cluster<br/>k3d-devops-lab"]
    B["dev"]
    C["staging"]
    D["prod"]
    E["vault"]
    F["external-secrets"]
    G["headlamp"]
    H["arc-systems"]
    I["arc-runners"]

    A --> B
    A --> C
    A --> D
    A --> E
    A --> F
    A --> G
    A --> H
    A --> I
```

## Kubernetes namespaces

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
- `terragrunt/platform` — Vault, External Secrets Operator, supporting secret resources, Headlamp, ARC controller, runner scale set, and runner RBAC.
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
