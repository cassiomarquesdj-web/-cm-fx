#!/usr/bin/env python3
"""Thumbnail 1280x720: 1 número grande + poucas palavras, alto contraste, sem rosto.
Uso: thumbnail.py saida.png "LINHA SUPERIOR" "NÚMERO" "LINHA INFERIOR" [cor_numero_hex]"""
import sys
from PIL import Image, ImageDraw, ImageFont
F = "/usr/share/fonts/opentype/inter/Inter-{}.otf"
out, top, big, bot = sys.argv[1:5]; col = sys.argv[5] if len(sys.argv) > 5 else "#F5B041"
im = Image.new("RGB", (1280, 720), "#0E1116"); d = ImageDraw.Draw(im)
for k in range(0, 720, 4):  # degradê sutil
    g = int(14 + 14*k/720); d.line([(0, k), (1280, k)], fill=(g, g+4, g+10), width=4)
d.rectangle([0, 0, 24, 720], fill="#2ECC71")
def fit(txt, face, maxw, start):
    s = start
    while ImageFont.truetype(F.format(face), s).getlength(txt) > maxw: s -= 4
    return ImageFont.truetype(F.format(face), s)
ft = fit(top, "ExtraBold", 1100, 76); d.text((80, 70), top, font=ft, fill="#F2F4F7")
fb = fit(big, "Black", 1140, 260); d.text((80, 190), big, font=fb, fill=col, stroke_width=0)
fl = fit(bot, "ExtraBold", 1100, 80); d.text((80, 560), bot, font=fl, fill="#FF5A4F")
im.save(out, optimize=True); print(out)
