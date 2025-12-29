#!/bin/bash

# Quick installation script - Run this in your terminal
# Copy and paste these commands one by one, or run the whole script

echo "🔧 Installing Prerequisites"
echo "============================"
echo ""

# Step 1: Install Homebrew
echo "📦 Step 1: Installing Homebrew..."
echo "   (This will ask for your password)"
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Step 2: Add to PATH
echo ""
echo "📦 Step 2: Adding Homebrew to PATH..."
if [ -f /opt/homebrew/bin/brew ]; then
    # Apple Silicon
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
    echo "✅ Added for Apple Silicon Mac"
else
    # Intel
    echo 'eval "$(/usr/local/bin/brew shellenv)"' >> ~/.zprofile
    eval "$(/usr/local/bin/brew shellenv)"
    echo "✅ Added for Intel Mac"
fi

# Step 3: Install Terraform
echo ""
echo "📦 Step 3: Installing Terraform..."
brew install terraform

# Step 4: Install AWS CLI
echo ""
echo "📦 Step 4: Installing AWS CLI..."
brew install awscli

# Step 5: Verify
echo ""
echo "🔍 Verifying installations..."
echo "=============================="
terraform --version
aws --version

echo ""
echo "✅ Installation complete!"
echo ""
echo "Next: Run 'aws configure' to set up your AWS credentials"

