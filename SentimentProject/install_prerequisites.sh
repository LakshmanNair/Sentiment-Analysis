#!/bin/bash

# Script to install Terraform and AWS CLI on macOS
# This script will install Homebrew first if needed, then install the tools
set -e

echo "🔧 Installing Prerequisites for Canadian Sentiment Tracker"
echo "=========================================================="
echo ""

# Check if Homebrew is installed
if ! command -v brew &> /dev/null; then
    echo "📦 Homebrew not found. Installing Homebrew..."
    echo "   (This will ask for your password)"
    echo ""
    
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    
    # Add Homebrew to PATH (for Apple Silicon Macs)
    if [ -f /opt/homebrew/bin/brew ]; then
        echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
        eval "$(/opt/homebrew/bin/brew shellenv)"
    fi
    
    echo ""
    echo "✅ Homebrew installed successfully!"
    echo ""
else
    echo "✅ Homebrew is already installed"
    echo ""
fi

# Update Homebrew
echo "🔄 Updating Homebrew..."
brew update

# Install Terraform
echo ""
echo "📦 Installing Terraform..."
if command -v terraform &> /dev/null; then
    echo "   Terraform is already installed: $(terraform --version | head -1)"
else
    brew install terraform
    echo "✅ Terraform installed successfully!"
fi

# Install AWS CLI
echo ""
echo "📦 Installing AWS CLI..."
if command -v aws &> /dev/null; then
    echo "   AWS CLI is already installed: $(aws --version)"
else
    brew install awscli
    echo "✅ AWS CLI installed successfully!"
fi

# Verify installations
echo ""
echo "🔍 Verifying installations..."
echo "=============================="
echo ""

if command -v terraform &> /dev/null; then
    TERRAFORM_VERSION=$(terraform --version | head -1)
    echo "✅ Terraform: $TERRAFORM_VERSION"
else
    echo "❌ Terraform: Not found"
fi

if command -v aws &> /dev/null; then
    AWS_VERSION=$(aws --version)
    echo "✅ AWS CLI: $AWS_VERSION"
else
    echo "❌ AWS CLI: Not found"
fi

echo ""
echo "✨ Installation complete!"
echo ""
echo "📋 Next steps:"
echo "1. Configure AWS CLI: aws configure"
echo "2. Package Lambda: ./scripts/package_lambda.sh"
echo "3. Deploy: ./scripts/deploy.sh"
echo ""

