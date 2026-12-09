output "namespace_names" {
  description = "Names of namespaces managed by Terraform"
  value       = keys(kubernetes_namespace_v1.this)
}