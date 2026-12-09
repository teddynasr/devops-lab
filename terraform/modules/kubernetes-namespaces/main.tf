provider "kubernetes" {
  config_path    = pathexpand("~/.kube/config")
  config_context = var.kubernetes_context
}

resource "kubernetes_namespace_v1" "this" {
  for_each = var.namespaces

  metadata {
    name = each.value

    labels = {
      name = each.value
    }
  }
}