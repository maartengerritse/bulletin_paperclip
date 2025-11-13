#!/usr/bin/env python3
"""
Simple App Icon Generator for Morning Bulletin
Requires: PIL (install with: pip3 install pillow)
"""

try:
    from PIL import Image, ImageDraw, ImageFont
except ImportError:
    print("PIL not installed. Run: pip3 install pillow")
    exit(1)

# Create 1024x1024 icon
size = 1024
img = Image.new('RGB', (size, size), color='#FAF8F3')
draw = ImageDraw.Draw(img)

# Draw newspaper/document icon
margin = 180
# Outer rounded rectangle (paper)
draw.rounded_rectangle(
    [(margin, margin), (size - margin, size - margin)],
    radius=40,
    fill='#333333'
)

# Inner content (lines representing text)
inner_margin = margin + 80
line_color = '#FAF8F3'
line_width = 8

# Title line (thick)
draw.rounded_rectangle(
    [(inner_margin, inner_margin + 40), (size - inner_margin, inner_margin + 70)],
    radius=4,
    fill=line_color
)

# Subtitle lines
for i, length_ratio in enumerate([1.0, 1.0, 0.7], start=1):
    y = inner_margin + 140 + (i * 80)
    draw.rounded_rectangle(
        [(inner_margin, y), (size - inner_margin - int((1 - length_ratio) * 400), y + line_width)],
        radius=4,
        fill=line_color
    )

# Two circles at bottom (representing hosts/people)
circle_y = size - margin - 120
circle_radius = 40
draw.ellipse(
    [(inner_margin + 50, circle_y), (inner_margin + 50 + circle_radius * 2, circle_y + circle_radius * 2)],
    fill=line_color
)
draw.ellipse(
    [(inner_margin + 180, circle_y), (inner_margin + 180 + circle_radius * 2, circle_y + circle_radius * 2)],
    fill=line_color
)

# Save
output_path = 'MorningBulletin/App/Assets.xcassets/AppIcon.appiconset/icon-1024.png'
img.save(output_path, 'PNG')
print(f"✓ Icon created: {output_path}")
print("\nNext steps:")
print("1. Open Xcode")
print("2. Navigate to Assets.xcassets → AppIcon")
print("3. Drag icon-1024.png into the 1024x1024 slot")
print("\nOr use https://www.appicon.co to generate all sizes")
