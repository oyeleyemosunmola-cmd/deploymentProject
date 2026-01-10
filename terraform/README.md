# Hello-SVC AWS Deployment

This Terraform configuration deploys the hello-svc application to AWS with the following features:

## Architecture

- **EC2 instances** running Amazon Linux 2023
- **Docker & Docker Compose** for containerization
- **Nginx** for SSL termination and HTTP→HTTPS redirect
- **Self-signed SSL certificates**
- **CloudWatch** for centralized logging
- **VPC** with public subnet and Internet Gateway
- **Security Groups** allowing ports 80, 443, and 22

## Prerequisites

1. AWS CLI configured with credentials
   ```bash
   aws configure
   ```

2. Terraform installed (v1.0+)
   ```bash
   terraform version
   ```

3. (Optional) SSH key pair in AWS for instance access

## Deployment Steps

### Deploy Staging Environment

```bash
cd terraform
terraform init
terraform workspace new staging || terraform workspace select staging
terraform apply -var-file="staging.tfvars"
```

### Deploy Production Environment

```bash
terraform workspace new production || terraform workspace select production
terraform apply -var-file="production.tfvars"
```

## Accessing the Environments

After deployment, Terraform will output:
- `public_ip` - Public IP address
- `public_dns` - Public DNS name
- `http_url` - HTTP URL (redirects to HTTPS)
- `https_url` - HTTPS URL
- `cloudwatch_log_group` - CloudWatch log group name

### Test the deployment

```bash
# Test HTTP redirect (should return 301)
curl -I http://<public_dns>/hello

# Test HTTPS (use -k to ignore self-signed cert warning)
curl -k https://<public_dns>/hello
```

Expected response:
- Staging: `Hello! I am running in staging`
- Production: `Hello! I am running in production`

## Viewing Logs

### Via CloudWatch Console

1. Go to AWS CloudWatch → Log groups
2. Find `/hello-svc/staging` or `/hello-svc/production`
3. View streams: `nginx-access` and `nginx-error`

### Via AWS CLI

```bash
# View access logs
aws logs tail /hello-svc/staging --follow --format short

# Query logs
aws logs filter-log-events \
  --log-group-name /hello-svc/staging \
  --filter-pattern "GET /hello"
```

### Via SSH (if key configured)

```bash
ssh -i ~/.ssh/your-key.pem ec2-user@<public_ip>

# View logs
sudo docker-compose -f /home/ec2-user/hello-svc/docker-compose.yml logs -f nginx
```

## Cleanup

```bash
# Destroy staging
terraform workspace select staging
terraform destroy -var-file="staging.tfvars"

# Destroy production
terraform workspace select production
terraform destroy -var-file="production.tfvars"
```

## Requirements Checklist

- ✅ Service publicly accessible
- ✅ Two environments (staging and production)
- ✅ Different ENV values per environment
- ✅ Port 443 with SSL/TLS (self-signed)
- ✅ Port 80 redirects to 443
- ✅ Access logs viewable and queryable (CloudWatch)
- ✅ Infrastructure as Code (Terraform)

## Customization

### Adding SSH Key

Edit `staging.tfvars` or `production.tfvars`:
```hcl
ssh_key_name = "your-aws-key-name"
```

### Changing Region

```hcl
aws_region = "us-west-2"
```

### Restricting SSH Access

```hcl
allowed_ssh_cidr = "1.2.3.4/32"  # Your IP only
```

## Architecture Decisions

1. **EC2 over ECS/Fargate**: Simpler for self-signed certs, faster deployment
2. **Self-signed certificates**: No domain required, meets SSL requirement
3. **Nginx as reverse proxy**: Handles SSL termination and HTTP redirect
4. **CloudWatch**: AWS-native logging, queryable and scalable
5. **Terraform workspaces**: Separate state for each environment
6. **User-data script**: Automated instance initialization

## Scaling Considerations

### Horizontal Scaling
- Add Auto Scaling Group with Launch Template
- Application Load Balancer for traffic distribution
- Health checks on `/hello` endpoint

### Environment Isolation
- Separate AWS accounts or VPCs per environment
- Network ACLs for additional security
- Private subnets with NAT Gateway for enhanced security

### High Availability
- Multi-AZ deployment
- RDS or managed database if state needed
- S3 for static assets
- Route53 for DNS failover
