# Cloud Security Training - Misconfigured S3 Bucket Lab

## ⚠️ EDUCATIONAL PURPOSE ONLY

**WARNING**: This Terraform project intentionally creates insecure AWS resources for security training purposes. **DO NOT** use this configuration in production environments or with sensitive data.

## Overview

This training lab demonstrates common S3 bucket security misconfigurations that security consultants and cloud engineers should be able to identify and remediate. The project creates:

- An intentionally misconfigured S3 bucket with multiple security vulnerabilities
- An IAM user with read-only permissions for security auditing

## Security Misconfigurations Demonstrated

1. **Public Access Blocks Disabled** - All four public access block settings are set to `false`
2. **Public-Read ACL** - Bucket is configured with public-read access control list
3. **No Server-Side Encryption** - Data at rest is not encrypted
4. **No Versioning** - No protection against accidental deletion or overwrite
5. **No Access Logging** - No audit trail of bucket access

## Prerequisites

- **[OpenTofu](https://opentofu.org/docs/intro/install/) >= 1.6** (recommended) OR [Terraform](https://www.terraform.io/downloads) >= 1.0
- AWS Account with appropriate permissions
- AWS CLI configured with credentials
- Basic understanding of AWS IAM and S3

### OpenTofu vs Terraform

**We recommend using OpenTofu** for this project due to its open-source licensing (MPL 2.0). OpenTofu is a fork of Terraform that maintains compatibility while ensuring the project remains truly open source.

**Key Points:**
- **100% Compatible**: OpenTofu and Terraform commands are interchangeable (use `tofu` instead of `terraform`)
- **Licensing**: OpenTofu uses MPL 2.0, while Terraform switched to BSL (Business Source License) in 2023
- **Community**: OpenTofu is community-driven and part of the Linux Foundation
- **Drop-in Replacement**: All `.tf` files work with both tools without modification

**Installation:**

```bash
# OpenTofu (Recommended)
# macOS
brew install opentofu

# Linux
snap install opentofu --classic

# Verify installation
tofu version

# Terraform (Alternative)
# macOS
brew install terraform

# Verify installation
terraform version
```

**Note**: Throughout this README, we use `terraform` in commands for familiarity. Simply replace `terraform` with `tofu` if using OpenTofu:
- `terraform init` → `tofu init`
- `terraform plan` → `tofu plan`
- `terraform apply` → `tofu apply`
- `terraform destroy` → `tofu destroy`

## AWS Permissions Required

Your AWS user/role needs the following permissions to deploy this infrastructure:
- `s3:*` (for S3 bucket operations)
- `iam:*` (for IAM user and policy operations)

## Project Structure

```
.
├── main.tf          # Main configuration (compatible with both OpenTofu and Terraform)
├── .gitignore       # Git ignore rules (includes state files)
├── LICENSE          # MIT License
└── README.md        # This file
```

## Setup Instructions

### 1. Configure AWS Credentials

Ensure your AWS credentials are configured:

```bash
aws configure
```

Or set environment variables:

```bash
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"
```

### 2. Initialize OpenTofu/Terraform

Initialize to download required providers:

```bash
# Using OpenTofu (Recommended)
tofu init

# OR using Terraform
terraform init
```

### 3. Review the Plan

Preview what resources will be created:

```bash
terraform plan
```

### 4. Apply the Configuration

Create the resources:

```bash
terraform apply
```

Type `yes` when prompted to confirm.

### 5. View Outputs

After successful deployment, view the outputs:

```bash
terraform output
```

To view sensitive outputs (IAM credentials):

```bash
terraform output security_consultant_access_key_id
terraform output security_consultant_secret_access_key
```

## Using the Security Consultant IAM User

The created IAM user has:
- **ReadOnlyAccess** policy - Read access to all AWS services
- **SecurityAudit** policy - Additional permissions for security auditing

To use the consultant credentials:

```bash
export AWS_ACCESS_KEY_ID=$(terraform output -raw security_consultant_access_key_id)
export AWS_SECRET_ACCESS_KEY=$(terraform output -raw security_consultant_secret_access_key)

# Now run security audit commands
aws s3api get-bucket-acl --bucket $(terraform output -raw bucket_name)
aws s3api get-bucket-encryption --bucket $(terraform output -raw bucket_name)
aws s3api get-public-access-block --bucket $(terraform output -raw bucket_name)
```

## Learning Exercises

### Exercise 1: Identify Misconfigurations
1. Use AWS CLI or Console to audit the S3 bucket
2. Document all security issues found
3. Assess the risk level of each misconfiguration

### Exercise 2: Remediation Plan
1. Create a remediation plan for each vulnerability
2. Prioritize fixes based on risk
3. Document the proper Terraform configuration for each fix

### Exercise 3: Apply Fixes
1. Modify `main.tf` to fix the misconfigurations
2. Apply the changes with `terraform apply`
3. Verify fixes with AWS CLI commands

### Example Remediation (DO NOT PEEK UNTIL AFTER EXERCISE 2!)

<details>
<summary>Click to view remediation examples</summary>

```hcl
# Enable server-side encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "secure" {
  bucket = aws_s3_bucket.misconfigured_bucket.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Enable versioning
resource "aws_s3_bucket_versioning" "secure" {
  bucket = aws_s3_bucket.misconfigured_bucket.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Enable proper public access blocks
resource "aws_s3_bucket_public_access_block" "secure" {
  bucket = aws_s3_bucket.misconfigured_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Remove public ACL - use private instead
resource "aws_s3_bucket_acl" "secure_acl" {
  bucket = aws_s3_bucket.misconfigured_bucket.id
  acl    = "private"
}
```

</details>

## State Management

### Local State File

This project uses **local state storage** by default. The state file (`.tfstate`) contains:
- Resource IDs and attributes
- **SENSITIVE DATA** including IAM access keys
- Resource dependencies and metadata

### Critical Security Practices

#### 1. Never Commit State Files

The `.gitignore` file is configured to exclude:
```
*.tfstate
*.tfstate.*
*.tfstate.backup
```

**Verify before committing:**
```bash
git status
# Ensure no .tfstate files are listed
```

#### 2. Secure State File Storage

For real projects, use remote state backends:

```hcl
terraform {
  backend "s3" {
    bucket         = "your-terraform-state-bucket"
    key            = "path/to/state"
    region         = "us-east-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}
```

#### 3. State File Encryption

If using local state temporarily:
- Encrypt your disk/filesystem
- Use restricted file permissions: `chmod 600 terraform.tfstate` (or `tofu.tfstate`)
- Delete state files when done training

**Note**: Both OpenTofu and Terraform use the same state file format (`.tfstate`). You can switch between tools on the same project, though it's recommended to stick with one for consistency.

## Pre-Commit Secret Scanning

### Recommended Tools

#### 1. **detect-secrets** (by Yelp)
```bash
# Install
pip install detect-secrets

# Initialize baseline
detect-secrets scan > .secrets.baseline

# Run scan
detect-secrets scan --baseline .secrets.baseline
```

#### 2. **git-secrets** (by AWS)
```bash
# Install (macOS)
brew install git-secrets

# Setup for repository
git secrets --install
git secrets --register-aws

# Scan
git secrets --scan
```

#### 3. **TruffleHog**
```bash
# Install
pip install truffleHog

# Scan repository
trufflehog filesystem .
```

#### 4. **Gitleaks**
```bash
# Install (macOS)
brew install gitleaks

# Scan
gitleaks detect --source . --verbose
```

### Pre-Commit Hook Setup

Create `.pre-commit-config.yaml`:

```yaml
repos:
  - repo: https://github.com/Yelp/detect-secrets
    rev: v1.4.0
    hooks:
      - id: detect-secrets
        args: ['--baseline', '.secrets.baseline']

  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.18.0
    hooks:
      - id: gitleaks
```

Install and activate:

```bash
pip install pre-commit
pre-commit install
pre-commit run --all-files
```

### Manual Verification Before Commit

```bash
# Check what's being committed
git diff --cached

# Scan for secrets
gitleaks detect --source . --verbose

# Verify .gitignore is working
git status | grep -E '\.tfstate|\.tfvars'  # Should return nothing
```

## Destroying the Infrastructure

**IMPORTANT**: Always destroy the lab resources when you're done to avoid unnecessary AWS charges and security risks from intentionally misconfigured resources.

### Step 1: Review What Will Be Destroyed

First, see what Terraform plans to destroy:

```bash
terraform plan -destroy
```

This shows all resources that will be deleted.

### Step 2: Destroy Resources

Run the destroy command:

```bash
terraform destroy
```

You'll see output similar to:
```
Plan: 0 to add, 0 to change, 8 to destroy.

Do you really want to destroy all resources?
  Terraform will destroy all your managed infrastructure, as shown above.
  There is no undo. Only 'yes' will be accepted to confirm.

  Enter a value:
```

Type `yes` and press Enter to confirm.

### Step 3: Verify Destruction

After Terraform completes, verify all resources are deleted:

```bash
# Verify S3 bucket is gone
aws s3 ls | grep security-training

# Verify IAM user is deleted
aws iam get-user --user-name security-training-security-consultant
# Should return: "An error occurred (NoSuchEntity)"
```

Alternatively, check the AWS Console:
- **S3**: https://s3.console.aws.amazon.com/s3/buckets
- **IAM Users**: https://console.aws.amazon.com/iam/home#/users

### Step 4: Clean Up Local State Files

After destroying resources, optionally remove local state files:

```bash
# Remove state files (they contain sensitive data)
rm -f terraform.tfstate*

# Remove Terraform directory
rm -rf .terraform

# Remove lock file
rm -f .terraform.lock.hcl
```

**Security Note**: If you're committing this to a repository, the `.gitignore` already excludes these files. However, for training environments, it's good practice to delete them entirely.

### Troubleshooting Destroy Issues

**Problem: "Error deleting S3 bucket: BucketNotEmpty"**

Solution: Empty the bucket first:
```bash
BUCKET_NAME=$(terraform output -raw bucket_name)
aws s3 rm s3://$BUCKET_NAME --recursive
terraform destroy
```

**Problem: "Error deleting IAM user: DeleteConflict"**

Solution: Detach policies and delete access keys manually:
```bash
USER_NAME=$(terraform output -raw security_consultant_username)

# List and delete access keys
aws iam list-access-keys --user-name $USER_NAME
aws iam delete-access-key --user-name $USER_NAME --access-key-id <KEY_ID>

# Detach policies
aws iam detach-user-policy --user-name $USER_NAME --policy-arn arn:aws:iam::aws:policy/ReadOnlyAccess
aws iam detach-user-policy --user-name $USER_NAME --policy-arn arn:aws:iam::aws:policy/SecurityAudit

# Now retry destroy
terraform destroy
```

### Auto-Destroy with Timeout (Advanced)

For automated training environments, you can use `-auto-approve`:

```bash
# CAUTION: This destroys without confirmation
terraform destroy -auto-approve
```

**Warning**: Only use `-auto-approve` in automated scripts or CI/CD pipelines, never for manual operations.

## Additional Security Resources

- [AWS Security Best Practices](https://aws.amazon.com/security/best-practices/)
- [S3 Security Best Practices](https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html)
- [OpenTofu Documentation](https://opentofu.org/docs/)
- [Terraform Security Best Practices](https://developer.hashicorp.com/terraform/tutorials/configuration-language/sensitive-variables)
- [OWASP Cloud Security](https://owasp.org/www-project-cloud-security/)
- [Why OpenTofu?](https://opentofu.org/manifesto/)

## Cost Considerations

This lab uses minimal AWS resources:
- S3 bucket (minimal storage costs)
- IAM user (free)

**Estimated cost**: < $0.01/day

Always run `terraform destroy` when finished to avoid unnecessary charges.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Disclaimer

This project creates intentionally insecure infrastructure for educational purposes only. The maintainers are not responsible for any misuse or damages resulting from the use of this code. Always follow your organization's security policies and AWS best practices in production environments.

## Contributing

Contributions to improve the training experience are welcome! Please ensure any additions maintain the educational focus and clearly document security implications.

---

**Remember**: Security is a continuous practice. Use this lab to develop your skills in identifying and remediating cloud misconfigurations! 🔒
