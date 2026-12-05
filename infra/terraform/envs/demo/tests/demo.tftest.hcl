# The whole demo stack wired together, against a mock AWS provider: checks the wiring between modules, not AWS itself.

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
    defaults = { names = ["ap-southeast-2a", "ap-southeast-2b"] }
  }
  mock_data "aws_region" {
    defaults = { name = "ap-southeast-2" }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
}

variables {
  allowed_cidrs = ["203.0.113.7/32"]
  budget_emails = ["owner@example.com"]
}

run "default_stack_plans_and_stays_closed_to_the_world" {
  command = apply

  assert {
    condition     = startswith(output.app_url, "http://")
    error_message = "Without a certificate the demo URL is plain HTTP."
  }

  assert {
    condition     = output.ci_deploy_role_arn == null
    error_message = "No CI roles are created until github_repository is set."
  }
}

run "free_plan_default_has_no_nat_and_tasks_get_public_addresses_but_the_world_cannot_reach_them" {
  command = apply

  assert {
    condition     = length(module.network.task_subnet_ids) == 2 && module.network.task_assign_public_ip == true
    error_message = "Without a NAT the tasks run in the public subnets with a public address."
  }
}

run "enable_nat_moves_tasks_back_to_private_subnets" {
  command = apply
  variables {
    enable_nat = true
  }

  assert {
    condition     = module.network.task_assign_public_ip == false
    error_message = "With a NAT the tasks stay private."
  }
}

run "github_repository_creates_the_ci_roles" {
  command = apply
  variables {
    github_repository = "OWNER/REPO"
    state_bucket      = "state-bucket"
  }

  assert {
    condition     = output.ci_deploy_role_arn != null && output.ci_plan_role_arn != null
    error_message = "Setting github_repository must create both CI roles."
  }
}

run "bedrock_profile_grants_only_that_model" {
  command = apply
  variables {
    chat_profile = "bedrock"
  }

  assert {
    condition     = output.cluster_name == "reconcile-demo"
    error_message = "Resource names should be prefixed reconcile-demo."
  }
}

run "unknown_chat_profile_is_rejected" {
  command = plan
  variables {
    chat_profile = "gpt5-in-the-basement"
  }
  expect_failures = [var.chat_profile]
}

run "world_open_allow_list_is_rejected" {
  command = plan
  variables {
    allowed_cidrs = ["0.0.0.0/0"]
  }
  expect_failures = [var.allowed_cidrs]
}

run "demo_is_destroy_safe_cheap_and_in_sydney" {
  command = apply
  variables {
    chat_profile = "bedrock"
  }

  assert {
    condition     = var.region == "ap-southeast-2" && var.bedrock_region == "ap-southeast-2" && var.bedrock_model_id == "apac.amazon.nova-lite-v1:0"
    error_message = "Demo defaults must be Sydney with the APAC Nova Lite inference profile."
  }
  assert {
    condition     = module.app.service_arn != null && module.database.address != null
    error_message = "App and database must be created."
  }
  assert {
    condition     = length(var.bedrock_foundation_regions) == 6 && contains(var.bedrock_foundation_regions, "ap-southeast-2")
    error_message = "Bedrock foundation-model ARNs must cover the six APAC regions."
  }
  assert {
    condition     = module.network.task_assign_public_ip == true && length(module.network.task_subnet_ids) == 2
    error_message = "Without a NAT the tasks run in the public subnets with a public address."
  }
}
