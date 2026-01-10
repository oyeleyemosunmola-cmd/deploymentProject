# GitHub Actions CI/CD Setup Guide

This guide will help you set up automated deployments using GitHub Actions.

## How It Works

### Branch Strategy
- **`develop` branch** → Automatically deploys to **Staging**
- **`main` branch** → Automatically deploys to **Production**

### Workflow
1. Make changes and push to `develop`
2. GitHub Actions automatically deploys to staging
3. Test in staging environment
4. When ready, merge `develop` → `main` (via Pull Request)
5. GitHub Actions automatically deploys to production

## Setup Steps

### 1. Get Your AWS Credentials

You need your AWS Access Key ID and Secret Access Key:

```bash
# If you're using AWS CLI with configured credentials, you can find them at:
cat ~/.aws/credentials

# Or create new credentials in AWS Console:
# IAM → Users → Your User → Security credentials → Create access key
```

**Important:** These credentials need permissions for:
- EC2 (create/manage instances)
- VPC (create/manage networking)
- IAM (manage roles and policies)
- CloudWatch (create log groups)

### 2. Add Secrets to GitHub

1. Go to your GitHub repository
2. Click **Settings** → **Secrets and variables** → **Actions**
3. Click **New repository secret**
4. Add these two secrets:

   **Secret 1:**
   - Name: `AWS_ACCESS_KEY_ID`
   - Value: Your AWS access key (e.g., `AKIAIOSFODNN7EXAMPLE`)

   **Secret 2:**
   - Name: `AWS_SECRET_ACCESS_KEY`
   - Value: Your AWS secret key (e.g., `wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY`)

### 3. Configure Terraform Backend (Optional but Recommended)

For team collaboration, store Terraform state in S3:

```bash
# Create S3 bucket for Terraform state
aws s3 mb s3://hello-svc-terraform-state-$(aws sts get-caller-identity --query Account --output text)

# Update terraform/main.tf to add backend config:
terraform {
  backend "s3" {
    bucket = "hello-svc-terraform-state-YOUR-ACCOUNT-ID"
    key    = "terraform.tfstate"
    region = "us-east-1"
  }
}
```

### 4. Create the `develop` Branch

```bash
# Create develop branch from main
git checkout main
git checkout -b develop
git push -u origin develop
```

### 5. Protect Your Branches (Recommended)

In GitHub repository settings:

**For `main` branch:**
1. Go to **Settings** → **Branches**
2. Add rule for `main`
3. Enable:
   - ✅ Require pull request before merging
   - ✅ Require approvals (at least 1)
   - ✅ Require status checks to pass

**For `develop` branch:**
1. Add rule for `develop`
2. Enable:
   - ✅ Require status checks to pass

## Usage

### Deploying to Staging

```bash
# Make changes
git checkout develop
echo "// New feature" >> main.go
git add .
git commit -m "Add new feature"
git push origin develop

# GitHub Actions will automatically deploy to staging
# Check the Actions tab to see progress
```

### Promoting to Production

```bash
# Via Pull Request (Recommended)
1. Go to GitHub → Pull Requests
2. Click "New Pull Request"
3. Base: main ← Compare: develop
4. Create and merge the PR

# Or via command line
git checkout main
git merge develop
git push origin main

# GitHub Actions will automatically deploy to production
```

### Manual Deployment

You can also trigger deployments manually:

1. Go to **Actions** tab in GitHub
2. Select "Deploy to AWS" workflow
3. Click **Run workflow**
4. Select branch (`develop` or `main`)
5. Click **Run workflow**

## Monitoring Deployments

### View Deployment Status

1. Go to **Actions** tab
2. Click on the running workflow
3. See real-time logs

### Deployment URLs

After deployment completes, the workflow summary will show:
- Environment deployed
- URL to access the application
- Commit SHA

### Rollback

If a deployment fails or causes issues:

```bash
# Revert the commit
git revert <bad-commit-sha>
git push

# Or redeploy a previous version
git checkout <good-commit-sha>
git push --force  # Be careful with force push!
```

## Troubleshooting

### "Error configuring AWS credentials"

**Solution:** Check that your AWS secrets are correctly set in GitHub:
- Settings → Secrets and variables → Actions
- Verify `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` are present

### "Error locking state"

**Solution:** Another deployment might be running. Wait for it to complete or:
```bash
# Manually unlock (if stuck)
cd terraform
terraform force-unlock <lock-id>
```

### "Permission denied"

**Solution:** Your AWS credentials need more permissions. Add these policies:
- AmazonEC2FullAccess
- AmazonVPCFullAccess
- IAMFullAccess (or IAMReadOnlyAccess + specific permissions)
- CloudWatchLogsFullAccess

## Best Practices

### 1. Always Test in Staging First
Never push directly to `main`. Always:
```
develop → test in staging → PR to main → deploy to production
```

### 2. Use Pull Requests
- Require code reviews
- Run automated tests
- See the changes before deploying to production

### 3. Tag Releases
```bash
# After successful production deployment
git tag -a v1.0.0 -m "Release version 1.0.0"
git push origin v1.0.0
```

### 4. Monitor Your Deployments
- Check CloudWatch logs after deployment
- Test the URLs manually
- Set up alerts for errors

## Advanced: Environment-Specific Configurations

If you need different configurations per environment, update the workflow to use different variable files:

```yaml
# In .github/workflows/deploy.yml
- name: Terraform Apply (Staging)
  run: terraform apply -var-file="staging.tfvars" -var="app_version=${{ github.sha }}"
```

## Cost Management

Remember to destroy resources when not needed:

```bash
# Destroy staging (keep production)
cd terraform
terraform workspace select staging
terraform destroy -var-file="staging.tfvars"

# Or add a workflow to destroy on schedule
```

## Next Steps

- [ ] Set up automated testing before deployment
- [ ] Add Slack/email notifications for deployment status
- [ ] Implement blue/green deployments
- [ ] Set up monitoring and alerting
- [ ] Add database migrations to the pipeline
