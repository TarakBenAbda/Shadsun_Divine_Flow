#!/usr/bin/env python3
"""
Shadsun Divine Flow — rendu approximatif de la barre et de chaque onglet + contrôle de mise en page
Auteur : Tarak Ben Abda – décembre 2026
FR : Lit tests/layout_<onglet>.tsv (positions résolues par le client simulé),
     dessine une image par onglet et signale chevauchements et débordements.
EN : Draws each tab from resolved positions and flags overlaps / overflow.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__))
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed.ttf"
FONTB = "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf"
CONTROLS = {"Button", "FlatButton", "IconButton", "IconGlow", "CheckButton", "EditBox", "Close"}
problems = []
for tab in ["barre", "general", "hud", "keys", "keysbar", "macros", "situations", "learn", "learnseals", "learnattacks", "diag"]:
    path = os.path.join(HERE, f"layout_{tab}.tsv")
    rows = []
    for line in open(path, encoding="utf-8"):
        k, l, t, w, h, txt = (line.rstrip("\n").split("\t") + [""])[:6]
        rows.append((k, int(l), int(t), int(w), int(h), txt))
    fw, fh = rows[0][3], rows[0][4]
    S = 1.5
    img = Image.new("RGB", (int((fw + 40) * S), int((fh + 40) * S)), (60, 50, 40))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, int(11 * S)); fb = ImageFont.truetype(FONTB, int(11 * S))
    def R(l, t, w, h): return [(l + 20) * S, (t + 20) * S, (l + w + 20) * S, (t + h + 20) * S]
    d.rectangle(R(0, 0, fw, fh), fill=(28, 38, 58), outline=(184, 148, 82), width=3)
    items = rows[1:]
    for k, l, t, w, h, txt in items:
        if k == "Button":
            d.rounded_rectangle(R(l, t, w, h), 4, fill=(170, 30, 20), outline=(90, 90, 90))
            d.text(((l + w / 2 + 20) * S, (t + h / 2 + 20) * S), txt, fill=(255, 210, 0), font=fb, anchor="mm")
        elif k == "FlatButton":
            d.rectangle(R(l, t, w, h), fill=(10, 12, 16), outline=(77, 66, 46))
            d.text(((l + w / 2 + 20) * S, (t + h / 2 + 20) * S), txt, fill=(230, 192, 102), font=fb, anchor="mm")
        elif k in ("IconButton", "IconGlow"):
            col = (60, 255, 60) if k == "IconGlow" else (77, 66, 46)
            d.rectangle(R(l, t, w, h), fill=(90, 110, 140), outline=col, width=3 if k == "IconGlow" else 2)
        elif k == "KeyText" and txt:
            d.text(((l + 20) * S, (t + 20) * S), txt, fill=(255, 255, 255), font=f)
        elif k == "Close":
            d.rectangle(R(l, t, w, h), fill=(150, 30, 20), outline=(230, 192, 102))
        elif k == "CheckButton":
            d.rectangle(R(l + 3, t + 3, w - 6, h - 6), fill=(10, 10, 10), outline=(150, 150, 150))
        elif k == "EditBox":
            d.rectangle(R(l, t, w, h), fill=(8, 10, 14), outline=(77, 66, 46))
            d.multiline_text(((l + 26) * S, (t + 26) * S), "\n".join(txt[i:i + 95] for i in range(0, min(len(txt), 950), 95)), fill=(230, 230, 230), font=f)
        elif k == "FontString" and txt:
            d.text(((l + 20) * S, (t + 20) * S), txt, fill=(240, 230, 200), font=f)
    img.save(os.path.join(HERE, f"apercu_{tab}.png"))
    # Contrôles : débordement et chevauchements / checks
    def inter(a, b):
        # chevauchement de plus de 2 px (les onglets se touchent d'1 px exprès)
        ox = min(a[1] + a[3], b[1] + b[3]) - max(a[1], b[1])
        oy = min(a[2] + a[4], b[2] + b[4]) - max(a[2], b[2])
        return ox > 2 and oy > 2
    for it in items:
        k, l, t, w, h, txt = it
        if k in CONTROLS and w > 0 and (l < 4 or l + w > fw - 4 or t < 0 or t + h > fh - 4) and k != "Close":
            problems.append(f"{tab} : déborde du cadre : {k} « {txt} » ({l},{t},{w}x{h})")
    ctl = [i for i in items if i[0] in CONTROLS and i[3] > 0 and i[0] != "EditBox"]
    texts = [i for i in items if i[0] == "FontString" and i[5]]
    for i, a in enumerate(ctl):
        for b in ctl[i + 1:]:
            if inter(a, b): problems.append(f"{tab} : chevauchement {a[0]} « {a[5]} » / {b[0]} « {b[5]} »")
        for b in texts:
            if inter(a, b) and not (a[0] == "CheckButton"):
                problems.append(f"{tab} : texte sur un bouton : « {b[5][:40]} » / {a[0]} « {a[5]} »")
print("Mise en page :", "aucun problème" if not problems else f"{len(problems)} problème(s)")
for p in problems: print("  " + p)
sys.exit(1 if problems else 0)
