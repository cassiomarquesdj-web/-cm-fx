#!/usr/bin/env python3
"""Gera avatar (800x800), capa (2560x1440, área segura central 1546x423) e marca d'água (150x150)."""
from PIL import Image, ImageDraw, ImageFont
F = "/usr/share/fonts/opentype/inter/Inter-{}.otf"; fnt = lambda w, s: ImageFont.truetype(F.format(w), s)
BG, GREEN, AMBER, FG, GRAY = "#0E1116", "#2ECC71", "#F5B041", "#F2F4F7", "#8B95A5"
NOME = "CONTA REDONDA"

def logo(size, bg=True):
    im = Image.new("RGBA", (size, size), BG if bg else (0,0,0,0)); d = ImageDraw.Draw(im)
    m = size*0.12; d.ellipse([m, m, size-m, size-m], outline=GREEN, width=int(size*0.05))
    f = fnt("Black", int(size*0.42)); t = "R$"; w = d.textlength(t, font=f)
    d.text(((size-w)/2, size*0.5), t, font=f, fill=AMBER, anchor="lm"); return im

logo(800).convert("RGB").save("branding/avatar_800.png")
logo(150, bg=False).save("branding/marca_dagua_150.png")

W, H = 2560, 1440; im = Image.new("RGB", (W, H), BG); d = ImageDraw.Draw(im)
for k in range(0, H, 4):
    g = int(14 + 12*k/H); d.line([(0, k), (W, k)], fill=(g, g+4, g+10), width=4)
# gráfico decorativo (fora da área segura central de 1546x423 não essencial)
import math
pts = [(x, 1180 - 260*(x/W) - 40*math.sin(x/160)) for x in range(0, W+1, 20)]
d.line(pts, fill=GREEN, width=8); d.line([(x, y+90) for x, y in pts], fill=AMBER, width=6)
cx, cy = W//2, H//2
lg = logo(300, bg=False); im.paste(lg, (cx-773, cy-150), lg)
d.text((cx-440, cy-70), NOME, font=fnt("Black", 130), fill=FG, anchor="lm")
d.text((cx-436, cy+60), "Dinheiro explicado com dados oficiais", font=fnt("Bold", 52), fill=GREEN, anchor="lm")
d.text((cx-436, cy+125), "Sem enrolação. Sem promessa de enriquecer.", font=fnt("Medium", 38), fill=GRAY, anchor="lm")
im.save("branding/capa_2560x1440.png", optimize=True); print("ok")
