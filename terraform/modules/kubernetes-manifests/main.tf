provider "kubernetes" {
  config_path    = pathexpand("~/.kube/config")
  config_context = var.kubernetes_context
}

resource "kubernetes_manifest" "this" {
  for_each = var.manifest_files

  manifest = yamldecode(file(each.value))
}