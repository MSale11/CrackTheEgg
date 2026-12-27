import json
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont

OUTPUT_DIR = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 else os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "generated"))
with open(os.path.join(OUTPUT_DIR, "manifest.json"), encoding="utf-8") as handle:
    manifest = json.load(handle)

columns = 4
cell_width = 384
cell_height = 440
margin = 24
title_height = 100
rows = math.ceil(len(manifest["assets"]) / columns)
width = margin + columns * (cell_width + margin)
height = title_height + margin + rows * (cell_height + margin)
image = Image.new("RGB", (width, height), "#11182B")
draw = ImageDraw.Draw(image)
font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
bold_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
title_font = ImageFont.truetype(bold_path, 36) if os.path.exists(bold_path) else ImageFont.load_default()
label_font = ImageFont.truetype(bold_path, 23) if os.path.exists(bold_path) else ImageFont.load_default()
small_font = ImageFont.truetype(font_path, 18) if os.path.exists(font_path) else ImageFont.load_default()
draw.text((margin, 24), "COLOSSUS HATCH - P0 Starterpack", fill="#F4F7FF", font=title_font)
draw.text((margin, 68), "Original procedural Low-Poly assets | Blender " + manifest["blender_version"], fill="#8BE9FD", font=small_font)

for index, asset in enumerate(manifest["assets"]):
    row = index // columns
    column = index % columns
    x = margin + column * (cell_width + margin)
    y = title_height + margin + row * (cell_height + margin)
    draw.rounded_rectangle((x, y, x + cell_width, y + cell_height), radius=18, fill="#202A44", outline="#334A78", width=3)
    preview = Image.open(os.path.join(OUTPUT_DIR, asset["preview"])).convert("RGB")
    preview.thumbnail((cell_width - 16, 384), Image.Resampling.LANCZOS)
    image.paste(preview, (x + (cell_width - preview.width) // 2, y + 8))
    draw.text((x + 18, y + 392), asset["name"], fill="#FFFFFF", font=label_font)
    draw.text((x + 18, y + 420), f'{asset["triangles"]:,} triangles', fill="#8BE9FD", font=small_font)

output_path = os.path.join(OUTPUT_DIR, "previews", "Starterpack_ContactSheet.png")
image.save(output_path, optimize=True)
print(output_path)
