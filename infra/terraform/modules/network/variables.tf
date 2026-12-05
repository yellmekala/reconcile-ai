variable "name" {
  description = "Prefix for resource names."
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR block of the VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Number of availability zones to spread subnets over (2 keeps the demo cheap and still survives a zone loss for the app and load balancer)."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count must be 2 or 3: the load balancer needs at least two zones."
  }
}

variable "enable_nat" {
  description = "Create one NAT gateway for outbound traffic from private subnets. Default false: the AWS Free Plan blocks NAT gateways, and app tasks then run in the public subnets with a public address (inbound still closed except from the load balancer)."
  type        = bool
  default     = false
}
