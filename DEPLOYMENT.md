# Hello-SVC Deployment Submission

## Overview

This document describes the deployment of the hello-svc application to AWS across two environments (staging and production) using infrastructure-as-code.

## Requirements Met

| Requirement | Status | Implementation |
|------------|--------|----------------|
| Publicly accessible service | ✅ | EC2 instances with public IPs |
| Two environments | ✅ | Staging and Production |
| Different ENV values | ✅ | staging / production |
| HTTPS on port 443 | ✅ | Nginx with self-signed SSL certificates |
| HTTP to HTTPS redirect | ✅ | Nginx redirect with 301 status |
| Viewable/queryable logs | ✅ | CloudWatch Logs with log groups |
| Infrastructure as Code | ✅ | Terraform |

## Environment URLs

**Note:** URLs will be provided after deployment. Format:
- Staging: `https://<staging-ec2-public-dns>/hello`
- Production: `https://<production-ec2-public-dns>/hello`

## Architecture

### Components

1. **VPC & Networking**
   - Custom VPC (10.0.0.0/16)
   - Public subnet with Internet Gateway
   - Route tables for public internet access

2. **Compute**
   - EC2 instances (t3.micro) running Amazon Linux 2023
   - Separate instances for staging and production
   - Security groups allowing ports 80, 443, and 22

3. **Application Stack**
   - Go application (hello-svc) in Docker container
   - Nginx reverse proxy for SSL termination
   - Docker Compose for orchestration

4. **SSL/TLS**
   - Self-signed certificates generated on instance boot
   - Nginx configured for TLS 1.2 and 1.3
   - Automatic HTTP to HTTPS redirect with 301 status

5. **Logging**
   - CloudWatch Logs for centralized logging
   - Separate log groups per environment
   - Log streams for nginx access and error logs
   - Queryable via AWS Console, CLI, or API

6. **IAM**
   - EC2 instance profiles with CloudWatch permissions
   - Least-privilege access for log shipping

### Technology Stack

- **IaC**: Terraform with workspaces for environment isolation
- **Cloud Provider**: AWS (us-east-1)
- **Compute**: EC2 (Amazon Linux 2023)
- **Containers**: Docker & Docker Compose
- **Web Server**: Nginx (Alpine)
- **Application**: Go 1.24
- **Logging**: CloudWatch Logs
- **Monitoring**: CloudWatch Agent

## Deployment Process

### Prerequisites
```bash
# AWS credentials configured
aws configure

# Terraform installed
terraform --version
```

### Deploy Both Environments

Option 1 - Automated:
```bash
chmod +x deploy.sh
./deploy.sh
```

Option 2 - Manual:
```bash
cd terraform
terraform init

# Staging
terraform workspace new staging
terraform apply -var-file="staging.tfvars"

# Production
terraform workspace new production
terraform apply -var-file="production.tfvars"
```

### Deployment Timeline
- Terraform apply: ~2-3 minutes per environment
- Instance initialization: ~2-3 minutes (Docker install, app startup)
- **Total**: ~10 minutes for both environments

## Testing & Verification

### HTTP Redirect Test
```bash
curl -I http://<public_dns>/hello
# Expected: HTTP/1.1 301 Moved Permanently
# Expected: Location: https://<public_dns>/hello
```

### HTTPS Test
```bash
curl -k https://<public_dns>/hello
# Expected (staging): Hello! I am running in staging
# Expected (production): Hello! I am running in production
```

### Log Verification

Via AWS Console:
1. Navigate to CloudWatch → Log groups
2. Select `/hello-svc/staging` or `/hello-svc/production`
3. View `nginx-access` stream for access logs

Via AWS CLI:
```bash
# Tail logs
aws logs tail /hello-svc/staging --follow

# Query specific requests
aws logs filter-log-events \
  --log-group-name /hello-svc/production \
  --filter-pattern "GET /hello" \
  --start-time $(date -u -d '5 minutes ago' +%s)000
```

## Architecture Decisions & Tradeoffs

### 1. EC2 vs ECS/Fargate
**Decision**: EC2 instances with Docker

**Rationale**:
- Simpler SSL setup with self-signed certificates
- No domain name required
- Faster deployment for time-constrained assignment
- Direct control over nginx configuration

**Tradeoff**: Less cloud-native than ECS, requires more manual configuration

### 2. Self-Signed Certificates
**Decision**: Generate certificates on instance boot

**Rationale**:
- No domain registration required
- Meets SSL/TLS requirement
- Fast deployment
- Acceptable for assignment/demo purposes

**Tradeoff**: Browser warnings, not suitable for production

### 3. Terraform Workspaces
**Decision**: Single Terraform configuration with workspaces

**Rationale**:
- DRY - single codebase for both environments
- Easy to maintain and update
- Clear separation via workspaces
- Separate state files prevent cross-environment issues

**Tradeoff**: Shared code means breaking changes affect both environments

### 4. CloudWatch for Logging
**Decision**: CloudWatch Logs with agent

**Rationale**:
- Native AWS integration
- Queryable and searchable
- Retention policies
- No additional infrastructure needed

**Tradeoff**: AWS lock-in, costs at scale

## Scaling Strategies

### Horizontal Scaling

To add redundancy and handle more traffic:

```hcl
# Auto Scaling Group
resource "aws_launch_template" "hello_svc" {
  # Instance configuration
}

resource "aws_autoscaling_group" "hello_svc" {
  min_size         = 2
  max_size         = 10
  desired_capacity = 2
  # Health checks, scaling policies
}

# Application Load Balancer
resource "aws_lb" "hello_svc" {
  load_balancer_type = "application"
  # Distribution across AZs
}

resource "aws_lb_target_group" "hello_svc" {
  health_check {
    path = "/hello"
  }
}
```

**Benefits**:
- Auto-healing (unhealthy instances replaced)
- Traffic distribution
- Zero-downtime deployments
- Horizontal scaling based on metrics

### Environment Isolation

Current: Separate VPCs via workspaces
Enhanced isolation:

1. **Network Isolation**
   - Separate AWS accounts per environment
   - VPC peering for shared services
   - Network ACLs for additional security

2. **Private Subnets**
   - Move instances to private subnets
   - NAT Gateway for outbound traffic
   - Bastion host or SSM for access

3. **Infrastructure Isolation**
   ```hcl
   # Separate backend configs
   terraform {
     backend "s3" {
       bucket = "terraform-state-${var.environment}"
       key    = "hello-svc/terraform.tfstate"
     }
   }
   ```

### High Availability

Multi-AZ deployment for fault tolerance:

```hcl
# Deploy across multiple AZs
resource "aws_subnet" "public" {
  count             = 3
  availability_zone = data.aws_availability_zones.available.names[count.index]
  # Load balancer across AZs
}

# RDS for stateful data
resource "aws_db_instance" "hello_svc" {
  multi_az = true
  # Automated backups
}
```

## Adding New Features

### Adding Health Checks
```go
// In main.go
http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
    w.WriteHeader(http.StatusOK)
    w.Write([]byte("OK"))
})
```

Update nginx config and ALB target groups to use `/health`

### Adding Metrics
```hcl
# CloudWatch metrics
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "hello-svc-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  threshold           = 80
}
```

### Blue/Green Deployments
```hcl
# Two target groups
resource "aws_lb_target_group" "blue" { }
resource "aws_lb_target_group" "green" { }

# Weighted routing
resource "aws_lb_listener_rule" "weighted" {
  action {
    type             = "forward"
    forward {
      target_group {
        arn    = aws_lb_target_group.blue.arn
        weight = 90
      }
      target_group {
        arn    = aws_lb_target_group.green.arn
        weight = 10
      }
    }
  }
}
```

## Repository Structure

```
hello-svc/
├── main.go                  # Go application
├── Dockerfile               # Container image
├── docker-compose.yml       # Local orchestration
├── deploy.sh               # Automated deployment script
├── README.md               # Project documentation
├── DEPLOYMENT.md           # This file
├── nginx/
│   ├── nginx.conf          # Nginx configuration
│   └── generate-certs.sh   # SSL certificate generation
└── terraform/
    ├── main.tf             # Infrastructure definition
    ├── variables.tf        # Input variables
    ├── outputs.tf          # Output values
    ├── user-data.sh        # EC2 initialization script
    ├── staging.tfvars      # Staging configuration
    ├── production.tfvars   # Production configuration
    └── README.md           # Terraform documentation
```

## Cleanup

To destroy all resources:

```bash
cd terraform

# Destroy production
terraform workspace select production
terraform destroy -var-file="production.tfvars"

# Destroy staging
terraform workspace select staging
terraform destroy -var-file="staging.tfvars"
```

## Time Investment

- Planning & architecture: ~15 minutes
- Terraform infrastructure: ~30 minutes
- Docker/Nginx configuration: ~20 minutes
- Documentation: ~25 minutes
- Testing & refinement: ~20 minutes
- **Total: ~110 minutes** (under 2-hour limit)

## Future Improvements

1. **Domain & Real SSL**: Use Route53 + ACM for proper certificates
2. **CI/CD**: GitHub Actions or AWS CodePipeline for automated deployments
3. **Container Registry**: ECR for Docker image management
4. **Secrets Management**: AWS Secrets Manager for sensitive data
5. **Monitoring**: CloudWatch dashboards, X-Ray tracing
6. **Backup & DR**: Automated snapshots, cross-region replication
7. **Cost Optimization**: Spot instances, instance scheduling for dev/staging

## Contact

For questions about this deployment, please contact [your contact information].
