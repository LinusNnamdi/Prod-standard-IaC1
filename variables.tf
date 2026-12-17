#
#! GitHub Variables: normal configuration, such as CIDR ranges, cluster names and subnet IDs.
#! GitHub Secrets: sensitive values, such as private keys, API keys and credentials.
#! Terraform defaults: fallback values used when no other value is supplied.

#! ---- General ----
variable "aws_region" { #? Declares region variable.
  description = "AWS region to deploy into" #? Explains the variable.
  type        = string #? Type constraint restricting the type of value to accept, e.g. string or list(string)
  default     = "us-east-1"#? Default value to use when variable is not explicitly set. Here, i explicitly used [us-east-1]
}

variable "cluster_name" {
  description = "Name of the EKS cluster; also used as a prefix for related resources"
  type        = string
  default     = "pod5-eks"
}

#! ---- Networking ----
variable "vpc_name" {
  description = "Name tag of the VPC"
  type        = string
  default     = "pod5-vpc"
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "CIDRs of the two public subnets (one per availability zone)"
  type        = list(string) #? Notice that the accepted type is now list(strings), which is list of strings.
  default     = ["10.0.0.0/24", "10.0.1.0/24"]

  validation { #? Enforces input rules.
    condition     = length(var.public_subnet_cidrs) == 2 #? Requires exactly two entries.
    error_message = "Exactly two public subnet CIDRs are required."
  }
}

variable "private_subnet_cidrs" {
  description = "CIDRs of the two private subnets where the worker nodes run"
  type        = list(string)
  default     = ["10.0.2.0/24", "10.0.3.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "Exactly two private subnet CIDRs are required."
  }
}

variable "security_group_ingress_cidr" { #? Allowed source IP range.
  description = "Source CIDR allowed by the allow_tls security group (22, 80, 443, 3000)"
  type        = string
  default     = "0.0.0.0/0"
}
#! For SSH port 22, use your own trusted public IP /32, or preferably avoid public SSH entirely.
#! Do not blindly use 0.0.0.0/0 for every port. HTTP/HTTPS may be public; administrative ports should be restricted.

#! ---- EKS cluster ----
variable "cluster_version" {
  description = "Kubernetes version for EKS (null = latest version EKS offers)"
  type        = string
  default     = null
}

variable "cluster_endpoint_public_access_cidrs" { #? Allowed API clients.
  description = "CIDRs allowed to reach the public EKS API endpoint (restrict to your IPs for better security)"
  type        = list(string)
  default     = ["0.0.0.0/0"] #? Allows all IPv4 addresses, but restrict to your personal IP for better security.
}

variable "cluster_admin_arns" { #? Additional cluster administrators.
  description = "Extra IAM users/roles that get cluster-admin. The identity that runs terraform apply (the GitHub OIDC role) is admin automatically, so do NOT list it here."
  type        = list(string)
  default     = ["arn:aws:iam::191611156690:role/POD5-Admin-OIDC-Role"] #TODO: Replace, or remove since we are using Github OIDC role.
}

#! ---- Worker nodes ----
variable "node_instance_types" { #? variable name for other terraform files to access this EC2 worker.
  description = "EC2 instance types for the managed node group"
  type        = list(string)
  default     = ["t2.medium"]
}

variable "node_capacity_type" {
  description = "ON_DEMAND or SPOT"
  type        = string
  default     = "SPOT"
}

variable "node_disk_size" {
  description = "Root disk size (GiB) of each worker node"
  type        = number
  default     = 20
}

variable "node_desired_size" {
  description = "Desired number of worker nodes"
  type        = number
  default     = 2 # 4 x t2.medium hit the 17-pods-per-node limit
}

variable "node_min_size" {
  description = "Minimum number of worker nodes"
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum number of worker nodes"
  type        = number
  default     = 5
}

variable "key_pair_name" {
  description = "Name of the EC2 key pair (private key is written to <name>.pem)"
  type        = string
  default     = "pod5-eks-key"
}

#! ---- Helm chart versions ----
variable "cert_manager_chart_version" {
  description = "cert-manager Helm chart version"
  type        = string
  default     = "v1.21.2"
}

variable "nginx_ingress_chart_version" {
  description = "F5 NGINX Ingress Controller Helm chart version"
  type        = string
  default     = "2.7.2"
}

variable "argocd_chart_version" {
  description = "Argo CD Helm chart version"
  type        = string
  default     = "10.10.1"
}

#! ---- Ingress / TLS ----
variable "nginx_ingress_replicas" {#? NGINX pod count.
  description = "Number of NGINX ingress controller pods"
  type        = number
  default     = 1 #? Use at least 2 for production availability, with sufficient worker capacity.
}

variable "ingress_class_name" { #? Identifies your Ingress controller.
  description = "IngressClass created by the NGINX ingress controller"
  type        = string
  default     = "nginx"
}

variable "cluster_issuer_name" {
  description = "Name of the cert-manager ClusterIssuer (used in Ingress annotations)"
  type        = string
  default     = "letsencrypt-prod"
}

variable "letsencrypt_server" { #? ACME API endpoint.
  description = "ACME server URL (production; use the staging URL for testing)"
  type        = string
  default     = "https://acme-v02.api.letsencrypt.org/directory"
}

variable "letsencrypt_email" {
  description = "Optional contact email for the Let's Encrypt account"
  type        = string
  default     = "linusemailaddress@gmail.com" #TODO: Replace Use your own email address.
}

#! ---- Argo CD ----
variable "argocd_hostname" { #? Public Argo CD Url.
  description = "Public hostname for the Argo CD UI (must match manifests/argocd-ingress.yaml)"
  type        = string
  default     = "argocd.pod5ecomm.store"
}

#! ---- EFS ----
variable "efs_transition_to_ia" { #? EFS lifecycle policy.
  description = "When EFS moves unused files to Infrequent Access"
  type        = string
  default     = "AFTER_30_DAYS"
}

#! ---- kubeconfig in S3 ----
variable "kubeconfig_bucket" {
  description = "S3 bucket where the admin kubeconfig is uploaded"
  type        = string
  default     = "pod5-state-bucket-916657620282" #TODO: Replace Use your own bucket if you intend to store kubeconfig there.
}
#! Security warning: An admin kubeconfig can provide powerful 
#! cluster access. Prefer generating short-lived access through 
#! AWS IAM rather than storing long-lived administrator credentials. 
#! If you must save kubeconfig in the S3 bucket, encrypt it, restrict 
#! access and avoid public access.

variable "kubeconfig_s3_key" { #? S3 object path.
  description = "S3 object key of the admin kubeconfig"
  type        = string
  default     = "eks/kubeconfig"
}
