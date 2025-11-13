#!/bin/bash

# This script creates a simple app icon for Morning Bulletin
# It uses ImageMagick - install with: brew install imagemagick

# Check if ImageMagick is installed
if ! command -v convert &> /dev/null; then
    echo "ImageMagick is not installed. Install it with: brew install imagemagick"
    exit 1
fi

OUTPUT_DIR="MorningBulletin/App/Assets.xcassets/AppIcon.appiconset"

# Create a simple icon at 1024x1024 (required for App Store)
convert -size 1024x1024 xc:"#FAF8F3" \
    -fill "#333333" \
    -draw "roundrectangle 200,200 824,824 40,40" \
    -fill "#FAF8F3" \
    -draw "line 300,350 724,350" \
    -draw "line 300,450 724,450" \
    -draw "line 300,550 650,550" \
    -draw "circle 350,700 380,700" \
    -draw "circle 500,700 530,700" \
    "$OUTPUT_DIR/icon-1024.png"

echo "App icon created at $OUTPUT_DIR/icon-1024.png"
echo ""
echo "To use it:"
echo "1. Open Xcode"
echo "2. Navigate to Assets.xcassets → AppIcon"
echo "3. Drag icon-1024.png into the '1024x1024' slot"
echo ""
echo "Or use online tools like:"
echo "- https://www.appicon.co (upload 1024x1024 and get all sizes)"
echo "- https://makeappicon.com"
