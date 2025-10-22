# Pin Terraform/Core requirements early to satisfy linters
terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket = "sctp-ce11-tfstate"
    key    = "alfatah-s3-tf-ci.tfstate"
    region = "us-east-1"
  }
}

provider "aws" {
  region = "us-east-1"
}

data "aws_caller_identity" "current" {}

# If your IAM user/ARN contains dots or uppercase, sanitize for S3
locals {
  raw_prefix = split("/", data.aws_caller_identity.current.arn)[1]
  # S3 rules: lowercase letters, numbers, and hyphens only; must start/end with letter/number
  name_prefix = regexreplace(lower(local.raw_prefix), "[^a-z0-9-]", "-")
  account_id  = data.aws_caller_identity.current.account_id
}

# Core bucket
resource "aws_s3_bucket" "s3_tf" {
  bucket = "${local.name_prefix}-s3-tf-bkt-${local.account_id}"

  tags = {
    Project   = "Terraform-CI"
    ManagedBy = "GitHub Actions"
    Owner     = "alfatah"
    Env       = "ci"
  }
}

# Strongly recommended with AWS provider v5 to avoid ACL issues
resource "aws_s3_bucket_ownership_controls" "this" {
  bucket = aws_s3_bucket.s3_tf.id
  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}

# Block all forms of public access (Checkov happy)
resource "aws_s3_bucket_public_access_block" "this" {
  bucket                  = aws_s3_bucket.s3_tf.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Enable versioning (Checkov CKV_AWS_18)
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.s3_tf.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Server-side encryption by default (Checkov CKV_AWS_21)
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.s3_tf.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
