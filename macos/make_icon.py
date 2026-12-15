# Draws a minimal monochrome "network" icon (1024x1024).
import sys
from PIL import Image, ImageDraw
S = 1024
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(img)
m = 100
d.rounded_rectangle([m, m, S - m, S - m], radius=185, fill=(0, 0, 0, 255))
nodes = [(330, 360), (690, 300), (520, 560), (320, 720), (720, 700)]
edges = [(0, 2), (1, 2), (2, 3), (2, 4), (0, 1), (3, 4)]
for a, b in edges:
    d.line([nodes[a], nodes[b]], fill=(255, 255, 255, 255), width=18)
for i, (x, y) in enumerate(nodes):
    r = 62 if i == 2 else 44
    d.ellipse([x - r, y - r, x + r, y + r], fill=(0, 0, 0, 255), outline=(255, 255, 255, 255), width=18)
img.save(sys.argv[1])
