#!/bin/bash

# Script to detect which data products have changes and output the affected repositories
# Usage: ./detect-changes.sh <before_commit> <after_commit>

set -e

BEFORE_COMMIT="$1"
AFTER_COMMIT="$2"

echo "🔍 Detecting changes between commits..."
echo "Before: $BEFORE_COMMIT"
echo "After: $AFTER_COMMIT"

# Get changed files in this push
if [ "$BEFORE_COMMIT" = "0000000000000000000000000000000000000000" ]; then
  # First commit, check all files
  changed_files=$(git ls-files)
  echo "📝 First commit detected - checking all files"
else
  # Compare with previous commit
  changed_files=$(git diff --name-only "$BEFORE_COMMIT" "$AFTER_COMMIT")
  echo "📝 Comparing commits for changes"
fi

echo ""
echo "📋 Changed files:"
echo "$changed_files"
echo ""

# Parse data-products.json to get mappings
if [ ! -f "config/data-products.json" ]; then
  echo "❌ Error: config/data-products.json not found"
  exit 1
fi

data_products=$(cat config/data-products.json | jq -r '.["data-products"][] | "\(.name):\(.repository)"')
echo "🗂️  Available data products:"
echo "$data_products"
echo ""

# Find affected data products
affected_products=""

while IFS= read -r line; do
  if [[ $line == Data-Products/* ]]; then
    echo "🎯 Processing: $line"
    
    # Extract folder name (e.g., DP-1 from Data-Products/DP-1/...)
    folder=$(echo "$line" | cut -d'/' -f2)
    echo "   📁 Folder: $folder"
    
    # Find corresponding repository from config
    while IFS=':' read -r name repo; do
      # Match folder name with data product name pattern
      if [[ "$name" == *"$folder"* ]] || [[ "$folder" == *"$(echo $name | sed 's/Data-Product-/DP-/')"* ]]; then
        if [[ ! "$affected_products" =~ "$repo" ]]; then
          if [ -n "$affected_products" ]; then
            affected_products="$affected_products,$repo"
          else
            affected_products="$repo"
          fi
          echo "   ✅ Matched to repository: $repo"
        else
          echo "   ⏭️  Repository already in list: $repo"
        fi
        break
      fi
    done <<< "$data_products"
  fi
done <<< "$changed_files"

echo ""
echo "🎯 Affected data products: $affected_products"

# Set GitHub Actions outputs
if [ -n "$affected_products" ]; then
  # Convert comma-separated list to JSON array
  json_array="[\"$(echo "$affected_products" | sed 's/,/","/g')\"]"
  echo "affected-data-products=$json_array" >> "$GITHUB_OUTPUT"
  echo "has-changes=true" >> "$GITHUB_OUTPUT"
  echo "✅ Changes detected - will notify affected repositories"
else
  echo "affected-data-products=[]" >> "$GITHUB_OUTPUT"
  echo "has-changes=false" >> "$GITHUB_OUTPUT"
  echo "ℹ️  No data product changes detected"
fi

echo ""
echo "📤 GitHub Actions outputs set:"
echo "   affected-data-products: $json_array"
echo "   has-changes: $([ -n "$affected_products" ] && echo "true" || echo "false")"