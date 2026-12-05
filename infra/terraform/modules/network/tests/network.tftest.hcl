# terraform test, with a mock AWS provider: no account, no credentials, no cost.

mock_provider "aws" {
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::123456789012:role/mock" }
  }
  mock_resource "aws_cloudwatch_log_group" {
    defaults = { arn = "arn:aws:logs:ap-southeast-2:123456789012:log-group:/mock" }
  }
  mock_resource "aws_kms_key" {
    defaults = { arn = "arn:aws:kms:ap-southeast-2:123456789012:key/00000000-0000-0000-0000-000000000000" }
  }
  mock_resource "aws_ecr_repository" {
    defaults = { arn = "arn:aws:ecr:ap-southeast-2:123456789012:repository/mock", repository_url = "123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/mock" }
  }
  mock_resource "aws_ecs_service" {
    defaults = { id = "arn:aws:ecs:ap-southeast-2:123456789012:service/mock/mock" }
  }
  mock_resource "aws_lb" {
    defaults = { arn = "arn:aws:elasticloadbalancing:ap-southeast-2:123456789012:loadbalancer/app/mock/0123456789abcdef", dns_name = "mock-1234.ap-southeast-2.elb.amazonaws.com" }
  }
  mock_resource "aws_lb_target_group" {
    defaults = { arn = "arn:aws:elasticloadbalancing:ap-southeast-2:123456789012:targetgroup/mock/0123456789abcdef" }
  }
  mock_resource "aws_s3_bucket" {
    defaults = { arn = "arn:aws:s3:::mock-bucket" }
  }
  mock_resource "aws_secretsmanager_secret" {
    defaults = { arn = "arn:aws:secretsmanager:ap-southeast-2:123456789012:secret:mock-AbCdEf" }
  }
  mock_resource "aws_iam_openid_connect_provider" {
    defaults = { arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"] }
  }
  mock_data "aws_region" {
    defaults = { name = "ap-southeast-2" }
  }
}

variables {
  name = "t"
}

run "two_zones_with_public_and_private_subnets" {
  command = apply

  assert {
    condition     = length(aws_subnet.public) == 2 && length(aws_subnet.private) == 2
    error_message = "Expected two public and two private subnets (two zones)."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.public : s.map_public_ip_on_launch == false])
    error_message = "Nothing should receive a public address automatically; the load balancer and NAT get theirs explicitly."
  }

}

run "default_has_no_nat_and_tasks_use_public_subnets" {
  command = apply

  assert {
    condition     = length(aws_nat_gateway.this) == 0 && length(aws_eip.nat) == 0
    error_message = "The default (Free Plan) must not create a NAT gateway or an elastic IP."
  }

  assert {
    condition     = length(aws_route_table.private.route) == 0
    error_message = "Without a NAT the private subnets must have no route to the internet."
  }

  assert {
    condition     = output.task_assign_public_ip == true && length(output.task_subnet_ids) == 2
    error_message = "Without a NAT the tasks run in the public subnets with a public address."
  }
}

run "enable_nat_creates_one_nat_and_keeps_tasks_private" {
  command = apply
  variables {
    enable_nat = true
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1 && length(aws_eip.nat) == 1
    error_message = "enable_nat must create exactly one NAT gateway."
  }

  assert {
    condition     = length(aws_route_table.private.route) == 1
    error_message = "With a NAT the private subnets get one default route."
  }

  assert {
    condition     = output.task_assign_public_ip == false
    error_message = "With a NAT the tasks stay private and get no public address."
  }
}

run "app_security_group_only_allows_https_and_postgres_out" {
  command = apply

  assert {
    condition     = aws_vpc_security_group_egress_rule.app_https.from_port == 443 && aws_vpc_security_group_egress_rule.app_postgres.from_port == 5432
    error_message = "App tasks may only go out on 443 and 5432."
  }

  assert {
    condition     = aws_vpc_security_group_egress_rule.app_postgres.cidr_ipv4 == "10.20.0.0/16"
    error_message = "Postgres egress must stay inside the VPC."
  }
}

run "default_security_group_is_closed" {
  command = apply

  assert {
    condition     = length(aws_default_security_group.default.ingress) == 0 && length(aws_default_security_group.default.egress) == 0
    error_message = "The default security group must have no rules."
  }
}

run "one_zone_is_rejected" {
  command = plan
  variables {
    az_count = 1
  }
  expect_failures = [var.az_count]
}
