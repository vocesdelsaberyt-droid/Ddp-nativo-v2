#!/usr/bin/env python3
"""Genera el informe PDF visual de la v17.9.11 (capturas a página completa).

Uso: informe_visual.py <dir_capturas> <salida.pdf> <resumen.json>
"""
import sys, os, json, glob
from reportlab.lib.pagesizes import portrait
from reportlab.lib.utils import ImageReader
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont

# Página = 1080×2400 px @300 dpi (2,7 × 6 in) → cada captura a sangre.
PW, PH = 1080 * 72 / 300, 2400 * 72 / 300
BG = (11 / 255, 11 / 255, 11 / 255)
INK = (237 / 255, 237 / 255, 237 / 255)
INK2 = (138 / 255, 138 / 255, 138 / 255)
EMBER = (255 / 255, 179 / 255, 61 / 255)
RED = (224 / 255, 66 / 255, 27 / 255)

def font():
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        try:
            name = "DejaVu" if p.endswith("DejaVuSans.ttf") else "DejaVu-Bold"
            pdfmetrics.registerFont(TTFont(name, p))
            return name
        except Exception:
            continue
    return "Helvetica"

def main():
    src, out, summary_path = sys.argv[1:4]
    f = font()
    summary = {}
    if os.path.exists(summary_path):
        summary = json.load(open(summary_path))
    c = canvas.Canvas(out, pagesize=(PW, PH))
    c.setFillColorRGB(*BG)
    c.rect(0, 0, PW, PH, fill=1, stroke=0)
    y = PH - 40
    c.setFont(f, 16); c.setFillColorRGB(*EMBER)
    c.drawString(30, y, "FUEGO · Dopamine Detox Phone v17.9.11")
    y -= 20
    c.setFont(f, 10); c.setFillColorRGB(*INK2)
    c.drawString(30, y, "Informe visual · paridad DOM web85 + DnD real · capturas a página completa")
    y -= 26
    c.setFont(f, 9); c.setFillColorRGB(*INK)
    rows = [
        ("Commit / run", summary.get("run", "—")),
        ("Variante", summary.get("variant", "—")),
        ("Compose reports", summary.get("compose", "—")),
        ("Paridad DOM web85", summary.get("dom", "—")),
        ("Comparación visual", summary.get("pixel", "—")),
        ("Gfxinfo (frames congelados)", summary.get("gfx", "—")),
        ("Monkey 250", summary.get("monkey", "—")),
    ]
    for k, v in rows:
        c.drawString(30, y, k + ":")
        c.setFillColorRGB(*(EMBER if "PASS" in str(v) or "0" == str(v)[:1] else INK2))
        c.drawString(150, y, str(v))
        c.setFillColorRGB(*INK)
        y -= 16
    c.showPage()
    # Una página por captura (a sangre, 1080×2400).
    files = sorted(glob.glob(os.path.join(src, "*.png")))
    for p in files:
        c.setFillColorRGB(*BG); c.rect(0, 0, PW, PH, fill=1, stroke=0)
        c.drawImage(ImageReader(p), 0, 0, PW, PH, preserveAspectRatio=False, mask="auto")
        c.setFont(f, 7); c.setFillColorRGB(*EMBER)
        c.drawString(6, PH - 10, os.path.basename(p))
        c.showPage()
    # El overlay/diff, si existen.
    for p in [os.path.join(src, "overlay_01_home_reposo.png"),
              os.path.join(src, "diff_01_home_reposo.png")]:
        if os.path.exists(p):
            c.setFillColorRGB(*BG); c.rect(0, 0, PW, PH, fill=1, stroke=0)
            c.drawImage(ImageReader(p), 0, 0, PW, PH, preserveAspectRatio=False, mask="auto")
            c.setFont(f, 7); c.setFillColorRGB(*EMBER)
            c.drawString(6, PH - 10, os.path.basename(p))
            c.showPage()
    c.save()
    print("PDF:", out, os.path.getsize(out), "bytes,", len(files), "capturas")

if __name__ == "__main__":
    main()
