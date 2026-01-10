packer {
  required_plugins {
    amazon = {
      version = ">= 1.0.0"
      source  = "github.com/hashicorp/amazon"
    }
  }
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "source_ami" {
  type    = string
  default = "ami-07ff62358b87c7116"  # Amazon Linux 2023
}

source "amazon-ebs" "hello_svc" {
  ami_name      = "hello-svc-{{timestamp}}"
  instance_type = "t3.micro"
  region        = var.aws_region
  source_ami    = var.source_ami
  ssh_username  = "ec2-user"

  tags = {
    Name        = "hello-svc-base-image"
    Environment = "base"
    CreatedBy   = "Packer"
  }
}

build {
  name = "hello-svc-ami"
  sources = [
    "source.amazon-ebs.hello_svc"
  ]

  provisioner "shell" {
    script = "setup.sh"
  }

  post-processor "manifest" {
    output     = "manifest.json"
    strip_path = true
  }
}
