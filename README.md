# Hello Net

A basic Go program that responds to requests with an environment variable templated into the response.

# Building and Running

## Locally

1. [Install Go](https://golang.org/doc/install)

1. Build and/or run

   ```
   go build main.go
   ./main
   ```

   or

   ```
   go run main.go
   ```

## With Docker

   ```
   docker build -t hello-world .
   docker run -e "ENV=production" --rm -p 8080:8080 hello-world
   ```

# Deploying to AWS

This project includes complete infrastructure-as-code for deploying to AWS with:
- Two environments (staging and production)
- HTTPS with self-signed certificates
- HTTP to HTTPS redirect
- CloudWatch logging

## Quick Deploy

```bash
chmod +x deploy.sh
./deploy.sh
```

For detailed instructions, see [terraform/README.md](terraform/README.md)

## Manual Deployment

```bash
cd terraform
terraform init

# Deploy staging
terraform workspace new staging
terraform apply -var-file="staging.tfvars"

# Deploy production
terraform workspace new production
terraform apply -var-file="production.tfvars"
```

# Interacting

## Locally

Visit `localhost:8080/hello` to see the response.

For example:
```
Hello! I am running in production
```

## AWS Deployment

After deploying to AWS, access via:
```bash
# HTTP (redirects to HTTPS)
curl -I http://<public_dns>/hello

# HTTPS (use -k for self-signed cert)
curl -k https://<public_dns>/hello
```
