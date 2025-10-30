#!/bin/bash

# Script to get data product information for a specific repository
# Usage: ./get-dp-info.sh <repository>

set -e

REPOSITORY="$1"

if [ -z "$REPOSITORY" ]; then
  echo "❌ Error: Repository parameter is required"
  echo "Usage: $0 <repository>"
  exit 1
fi

echo "🔍 Getting data product info for repository: $REPOSITORY"

# Check if config file exists
if [ ! -f "config/data-products.json" ]; then
  echo "❌ Error: config/data-products.json not found"
  exit 1
fi

# Find the data product name/folder that corresponds to this repository
data_product_name=$(jq -r '.["data-products"][] | select(.repository == "'"$REPOSITORY"'") | .name' config/data-products.json)

if [ -z "$data_product_name" ] || [ "$data_product_name" = "null" ]; then
  echo "❌ Error: No data product found for repository $REPOSITORY"
  exit 1
fi

# Also get the folder name (DP-1, DP-2, etc.)
folder_name=$(echo "$data_product_name" | sed 's/Data-Product-/DP-/')

echo "✅ Found data product:"
echo "   📦 Name: $data_product_name"
echo "   📁 Folder: $folder_name"
echo "   🔗 Repository: $REPOSITORY"

# Set GitHub Actions outputs
echo "data-product-name=$data_product_name" >> "$GITHUB_OUTPUT"
echo "data-product-folder=$folder_name" >> "$GITHUB_OUTPUT"

echo ""
echo "📤 GitHub Actions outputs set:"
echo "   data-product-name: $data_product_name"
echo "   data-product-folder: $folder_name"