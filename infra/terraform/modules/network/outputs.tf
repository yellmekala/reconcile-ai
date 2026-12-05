output "vpc_id" {
  value = aws_vpc.this.id
}

output "vpc_cidr" {
  value = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "app_security_group_id" {
  value = aws_security_group.app.id
}

# Where the app tasks run: the private subnets behind a NAT, otherwise the public subnets (with a public address).
output "task_subnet_ids" {
  value = var.enable_nat ? aws_subnet.private[*].id : aws_subnet.public[*].id
}

output "task_assign_public_ip" {
  value = !var.enable_nat
}
