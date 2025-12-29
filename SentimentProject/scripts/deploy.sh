#!/bin/bash

# Script to deploy the entire infrastructure

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INFRA_DIR="$PROJECT_ROOT/infrastructure"
ZIP_FILE="$PROJECT_ROOT/lambda_function.zip"

echo "🚀 Deploying Canadian Sentiment Tracker..."

# Check if Lambda package exists
if [ ! -f "$ZIP_FILE" ]; then
    echo "❌ Lambda package not found. Running package script first..."
    "$SCRIPT_DIR/package_lambda.sh"
fi

# Check if terraform.tfvars exists
if [ ! -f "$INFRA_DIR/terraform.tfvars" ]; then
    echo "❌ terraform.tfvars not found!"
    echo "Please copy terraform.tfvars.example to terraform.tfvars and configure it."
    exit 1
fi

# Navigate to infrastructure directory
cd "$INFRA_DIR"

# Initialize Terraform (if needed)
if [ ! -d ".terraform" ]; then
    echo "📦 Initializing Terraform..."
    terraform init
fi

# Validate Terraform configuration
echo "🔍 Validating Terraform configuration..."
terraform validate

# Plan deployment
echo "📋 Planning deployment..."
terraform plan -out=tfplan

# Ask for confirmation
read -p "Do you want to apply these changes? (yes/no): " -r
if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo "Deployment cancelled."
    rm -f tfplan
    exit 0
fi

# Apply changes
echo "🔨 Applying Terraform configuration..."
terraform apply tfplan

# Clean up plan file
rm -f tfplan

echo "✅ Deployment complete!"
echo ""
echo "📊 Next steps:"
echo "1. Check CloudWatch Logs: /aws/lambda/SentimentAnalyzerLambda"
echo "2. Wait for first scheduled run or trigger manually"
echo "3. Create Athena table using the query from terraform output"
echo ""
echo "To view outputs, run: cd infrastructure && terraform output"

