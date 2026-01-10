#!/bin/bash
# Generate self-signed SSL certificate

mkdir -p ssl
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout ssl/key.pem \
    -out ssl/cert.pem \
    -subj "/C=US/ST=State/L=City/O=Organization/CN=hello-svc"

echo "Self-signed certificate generated in ssl/ directory"
