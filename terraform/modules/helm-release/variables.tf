variable "kubernetes_context" {
  description = "Kubernetes context to connect to"
  type        = string
}

variable "release_name" {
  description = "Helm release name"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace"
  type        = string
}

variable "chart" {
  description = "Local chart path or remote chart name"
  type        = string
}

variable "chart_version" {
  description = "Helm chart version"
  type        = string
  default     = null
}

variable "repository" {
  description = "Helm chart repository URL"
  type        = string
  default     = null
}

variable "values_files" {
  description = "Environment-specific Helm values files"
  type        = list(string)
  default     = []
}