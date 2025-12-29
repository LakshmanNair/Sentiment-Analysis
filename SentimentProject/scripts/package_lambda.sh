#!/bin/bash

# Script to package Lambda function with dependencies

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LAMBDA_DIR="$PROJECT_ROOT/lambda"
BUILD_DIR="$PROJECT_ROOT/build"
ZIP_FILE="$PROJECT_ROOT/lambda_function.zip"

echo "📦 Packaging Lambda function..."

# Create build directory
mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

# Clean previous build
rm -rf ./*
rm -f "$ZIP_FILE"

# Copy Lambda function code
echo "Copying Lambda function code..."
cp "$LAMBDA_DIR/lambda_function.py" .

# Install dependencies
echo "Installing Python dependencies..."
pip install -r "$LAMBDA_DIR/requirements.txt" -t . --quiet

# Remove unnecessary files to reduce package size
echo "Cleaning up unnecessary files..."
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
find . -type f -name "*.pyc" -delete 2>/dev/null || true
find . -type f -name "*.pyo" -delete 2>/dev/null || true
find . -type d -name "*.dist-info" -exec rm -rf {} + 2>/dev/null || true
find . -type d -name "tests" -exec rm -rf {} + 2>/dev/null || true
find . -type d -name "test" -exec rm -rf {} + 2>/dev/null || true

# Create ZIP file
echo "Creating ZIP package..."
zip -r "$ZIP_FILE" . -q

# Get package size
PACKAGE_SIZE=$(du -h "$ZIP_FILE" | cut -f1)
echo "✅ Lambda package created: $ZIP_FILE ($PACKAGE_SIZE)"

# Check if package is too large (Lambda limit is 50MB unzipped, 250MB zipped)
ZIP_SIZE=$(stat -f%z "$ZIP_FILE" 2>/dev/null || stat -c%s "$ZIP_FILE" 2>/dev/null)
ZIP_SIZE_MB=$((ZIP_SIZE / 1024 / 1024))

if [ $ZIP_SIZE_MB -gt 50 ]; then
    echo "⚠️  Warning: Package size is ${ZIP_SIZE_MB}MB. Consider using Lambda Layers for dependencies."
fi

echo "✨ Packaging complete!"

