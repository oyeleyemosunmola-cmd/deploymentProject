#!/bin/bash
set -e

echo "==================================="
echo "Hello-SVC Deployment Script"
echo "==================================="

cd terraform

# Check if terraform is installed
if ! command -v terraform &> /dev/null; then
    echo "Error: Terraform is not installed"
    exit 1
fi

# Check if AWS credentials are configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo "Error: AWS credentials not configured"
    echo "Run: aws configure"
    exit 1
fi

echo ""
echo "Initializing Terraform..."
terraform init

echo ""
echo "==================================="
echo "Deploying STAGING environment"
echo "==================================="
terraform workspace new staging 2>/dev/null || terraform workspace select staging
terraform apply -var-file="staging.tfvars" -auto-approve

echo ""
echo "Staging deployment complete!"
echo "Waiting 30 seconds before deploying production..."
sleep 30

echo ""
echo "==================================="
echo "Deploying PRODUCTION environment"
echo "==================================="
terraform workspace new production 2>/dev/null || terraform workspace select production
terraform apply -var-file="production.tfvars" -auto-approve

echo ""
echo "==================================="
echo "Deployment Complete!"
echo "==================================="
echo ""
echo "Retrieving environment URLs..."
echo ""

echo "--- STAGING ---"
terraform workspace select staging
terraform output -json | jq -r '.'
echo ""

echo "--- PRODUCTION ---"
terraform workspace select production
terraform output -json | jq -r '.'
echo ""

echo "Note: The instances may take 2-3 minutes to fully initialize."
echo "Use 'curl -k <https_url>' to test (the -k flag ignores self-signed cert warnings)"
