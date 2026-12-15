# Icone dell'app installabile (PWA), dallo stesso disegno del logo in index.html (griglia 32x32).
# Uso: python3 icons/make_icons.py   (richiede Pillow)
import os
from PIL import Image, ImageDraw

NODES = [(9, 10, 2.4), (23, 8, 2.4), (16, 18, 3.3), (8.5, 24, 2.4), (24, 23.5, 2.4)]
EDGES = [(0, 2), (1, 2), (2, 3), (2, 4), (0, 1), (3, 4)]
HERE = os.path.dirname(os.path.abspath(__file__))

def icon(size, rounded, scale):
    """rounded: angoli trasparenti (icona normale); scale: quanto spazio occupa la rete (1 = come il logo)."""
    S = size * 4                                   # disegno grande, poi riduco: bordi lisci
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if rounded: d.rounded_rectangle([0, 0, S - 1, S - 1], radius=S * 7 / 32, fill='black')
    else: d.rectangle([0, 0, S, S], fill='black')
    u = S / 32 * scale; off = S / 2 - 16 * u        # rete centrata
    P = lambda x, y: (off + x * u, off + y * u)
    w = 1.7 * u
    for a, b in EDGES:
        d.line([P(*NODES[a][:2]), P(*NODES[b][:2])], fill='white', width=round(w))
    for x, y, r in NODES:
        cx, cy = P(x, y); R = r * u + w / 2
        d.ellipse([cx - R, cy - R, cx + R, cy + R], fill='white')
        R2 = r * u - w / 2
        d.ellipse([cx - R2, cy - R2, cx + R2, cy + R2], fill='black')
    return img.resize((size, size), Image.LANCZOS)

icon(192, True, 1).save(os.path.join(HERE, 'icon-192.png'))
icon(512, True, 1).save(os.path.join(HERE, 'icon-512.png'))
icon(512, False, .78).save(os.path.join(HERE, 'icon-maskable-512.png'))   # zona sicura: cerchio dell'80%
icon(180, False, .85).save(os.path.join(HERE, 'apple-touch-icon.png'))     # iOS arrotonda da solo
