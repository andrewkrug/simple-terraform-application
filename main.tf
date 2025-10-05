terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# MISCONFIGURATION: Allow public S3 buckets at account level
resource "aws_s3_account_public_access_block" "allow_public" {
  block_public_acls       = false  # INSECURE: Allows public ACLs
  block_public_policy     = false  # INSECURE: Allows public policies
  ignore_public_acls      = false  # INSECURE: Does not ignore public ACLs
  restrict_public_buckets = false  # INSECURE: Allows public buckets
}

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "security-training"
}

# INTENTIONALLY MISCONFIGURED S3 BUCKET FOR TRAINING
# This bucket demonstrates common security misconfigurations
resource "aws_s3_bucket" "misconfigured_bucket" {
  bucket = "${var.project_name}-vulnerable-bucket-${random_string.suffix.result}"

  tags = {
    Name        = "Intentionally Misconfigured Bucket"
    Environment = "Training"
    Purpose     = "Security Training - Demonstrates Bad Practices"
  }
}

resource "random_string" "suffix" {
  length  = 8
  special = false
  upper   = false
}

# MISCONFIGURATION 1: Public Access Block Disabled
resource "aws_s3_bucket_public_access_block" "misconfigured" {
  bucket = aws_s3_bucket.misconfigured_bucket.id

  block_public_acls       = false  # INSECURE: Should be true
  block_public_policy     = false  # INSECURE: Should be true
  ignore_public_acls      = false  # INSECURE: Should be true
  restrict_public_buckets = false  # INSECURE: Should be true
}

# MISCONFIGURATION 2: No Encryption Enabled
# (Intentionally not configuring aws_s3_bucket_server_side_encryption_configuration)

# MISCONFIGURATION 3: No Versioning
# (Intentionally not enabling versioning for data protection)

# MISCONFIGURATION 4: No Logging
# (Intentionally not configuring access logging)

# MISCONFIGURATION 5: Public Read Bucket Policy
resource "aws_s3_bucket_policy" "misconfigured_policy" {
  depends_on = [aws_s3_bucket_public_access_block.misconfigured]

  bucket = aws_s3_bucket.misconfigured_bucket.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.misconfigured_bucket.arn}/*"
      }
    ]
  })
}

# IAM User for Security Consultant with Read-Only Access
resource "aws_iam_user" "security_consultant" {
  name = "${var.project_name}-security-consultant"

  tags = {
    Role        = "Security Consultant"
    Environment = "Training"
  }
}

# Access key for the security consultant (for programmatic access)
resource "aws_iam_access_key" "security_consultant_key" {
  user = aws_iam_user.security_consultant.name
}

# Attach AWS managed ReadOnlyAccess policy
resource "aws_iam_user_policy_attachment" "security_consultant_readonly" {
  user       = aws_iam_user.security_consultant.name
  policy_arn = "arn:aws:iam::aws:policy/ReadOnlyAccess"
}

# Additional security auditor policy for better visibility
resource "aws_iam_user_policy_attachment" "security_audit" {
  user       = aws_iam_user.security_consultant.name
  policy_arn = "arn:aws:iam::aws:policy/SecurityAudit"
}

# Outputs
output "bucket_name" {
  description = "Name of the intentionally misconfigured S3 bucket"
  value       = aws_s3_bucket.misconfigured_bucket.id
}

output "bucket_arn" {
  description = "ARN of the misconfigured S3 bucket"
  value       = aws_s3_bucket.misconfigured_bucket.arn
}

output "security_consultant_username" {
  description = "IAM username for the security consultant"
  value       = aws_iam_user.security_consultant.name
}

output "security_consultant_access_key_id" {
  description = "Access Key ID for security consultant (SENSITIVE)"
  value       = aws_iam_access_key.security_consultant_key.id
  sensitive   = true
}

output "security_consultant_secret_access_key" {
  description = "Secret Access Key for security consultant (SENSITIVE)"
  value       = aws_iam_access_key.security_consultant_key.secret
  sensitive   = true
}

output "security_misconfigurations" {
  description = "List of intentional security misconfigurations in this environment"
  value = [
    "1. S3 bucket has public access blocks disabled",
    "2. S3 bucket uses public-read policy (publicly accessible)",
    "3. S3 bucket has no server-side encryption",
    "4. S3 bucket has no versioning enabled",
    "5. S3 bucket has no access logging configured"
  ]
}
