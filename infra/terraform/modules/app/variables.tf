variable "name" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  description = "Subnets the tasks run in. Private subnets behind a NAT, or the public subnets when assign_public_ip is true."
  type        = list(string)
}

variable "assign_public_ip" {
  description = "Give tasks a public address (needed to reach the internet and ECR without a NAT). Inbound stays closed: only the load balancer may connect."
  type        = bool
  default     = false
}

variable "idle_timeout_seconds" {
  description = "Load balancer idle timeout. 300 keeps the investigation event stream open between events (the default of 60 would cut it)."
  type        = number
  default     = 300
}

variable "cpu_architecture" {
  description = "ARM64 (cheaper Fargate) or X86_64. The container image must be built for the same architecture."
  type        = string
  default     = "ARM64"

  validation {
    condition     = contains(["ARM64", "X86_64"], var.cpu_architecture)
    error_message = "cpu_architecture must be ARM64 or X86_64."
  }
}

variable "bedrock_foundation_regions" {
  description = "Regions whose foundation-model ARN the task may use. Empty means this region only. A cross-region inference profile routes to several regions: list them, or use [\"*\"] while you check which ones, then narrow."
  type        = list(string)
  default     = []
}

variable "app_security_group_id" {
  description = "Security group attached to the tasks (owned by the network module)."
  type        = string
}

variable "allowed_cidrs" {
  description = "Source addresses allowed to reach the load balancer, for example [\"203.0.113.7/32\"]. Open-to-the-world is refused."
  type        = list(string)

  validation {
    condition     = length(var.allowed_cidrs) > 0 && !contains(var.allowed_cidrs, "0.0.0.0/0")
    error_message = "allowed_cidrs must list at least one address and must not contain 0.0.0.0/0."
  }
}

variable "certificate_arn" {
  description = "ACM certificate for HTTPS. Empty means plain HTTP on port 80 (demo only, restricted to allowed_cidrs)."
  type        = string
  default     = ""
}

variable "image_tag" {
  description = "Image tag to run, normally the git commit sha."
  type        = string
  default     = "bootstrap"
}

variable "environment" {
  description = "Non-secret environment variables for the container."
  type        = map(string)
}

variable "db_secret_arn" {
  type = string
}

variable "anchor_secret_arn" {
  type = string
}

variable "openai_secret_arn" {
  type = string
}

variable "anchor_bucket_arn" {
  type = string
}

variable "anchor_kms_key_arn" {
  type = string
}

variable "bedrock_model_ids" {
  description = "Foundation model ids the task may invoke. Empty means no Bedrock access at all."
  type        = list(string)
  default     = []
}

variable "cpu" {
  type    = number
  default = 1024
}

variable "memory" {
  type    = number
  default = 2048
}

variable "desired_count" {
  type    = number
  default = 2
}

variable "min_tasks" {
  type    = number
  default = 2
}

variable "max_tasks" {
  type    = number
  default = 4
}

variable "log_retention_days" {
  type    = number
  default = 14
}

variable "force_delete_repository" {
  description = "Delete the image repository even if it holds images (demo only)."
  type        = bool
  default     = true
}
