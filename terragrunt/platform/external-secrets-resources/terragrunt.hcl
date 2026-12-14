include "root" {
  path   = find_in_parent_folders("root.hcl")
  expose = true
}

dependencies {
  paths = [
    "../../cluster",
    "../external-secrets"
  ]
}

terraform {
  source = "../../../terraform/modules/kubernetes-manifests"
}

inputs = {
  kubernetes_context = include.root.locals.kubernetes_context

  manifest_files = {
    secret-store = "${get_repo_root()}/hashicorp/external-secrets/prod-secret-store.yaml"
    external-secret = "${get_repo_root()}/hashicorp/external-secrets/prod-postgres.yaml"
    arc-secret-store = "${get_repo_root()}/hashicorp/external-secrets/arc-secret-store.yaml"
    arc-github-auth = "${get_repo_root()}/hashicorp/external-secrets/arc-github-auth.yaml"
    prod-service-account = "${get_repo_root()}/hashicorp/external-secrets/prod-service-account.yaml"
    arc-service-account  = "${get_repo_root()}/hashicorp/external-secrets/arc-service-account.yaml"
  }
}