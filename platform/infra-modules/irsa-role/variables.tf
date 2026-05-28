variable "role_name" {
  description = "Name of the IAM role to create"
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace of the service account"
  type        = string
}

variable "service_account_name" {
  description = "ServiceAccount name to bind via IRSA"
  type        = string
}

variable "oidc_provider_arn" {
  description = "EKS OIDC provider ARN"
  type        = string
}

variable "oidc_provider_url" {
  description = "EKS OIDC issuer URL (e.g. https://oidc.eks.us-east-1.amazonaws.com/id/XXXX)"
  type        = string
}

variable "inline_policy_json" {
  description = "JSON string for a single inline IAM policy document (optional)"
  type        = string
  default     = null
}

variable "managed_policy_arns" {
  description = "List of managed policy ARNs to attach (optional)"
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Resource tags"
  type        = map(string)
  default     = {}
}
