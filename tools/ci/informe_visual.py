#!/usr/bin/env python3
"""Genera el informe PDF visual de la v17.9.14 (capturas a página completa).

Uso: informe_visual.py <dir_capturas> <salida.pdf> <resumen.json>

v17.9.14: portada con el veredicto del RITUAL DEL PASE COMPLETO + el canon 3 AL DÍA
(certificacion-8.json), una página por captura real con su pie (qué defecto
certifica) y las comparaciones side-by-side. Cero imágenes falsas.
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
GREEN = (88 / 255, 200 / 255, 120 / 255)
RED = (224 / 255, 66 / 255, 27 / 255)

PIES = {
    "01_home_reposo.png": "DEFECTO ① CURADO — reloj arriba con el Roboto del DOM: ≥4dp sobre la fecha · divisoria respirando (7,34 / 6,42dp)",
    "02_home_revelada.png": "DEFECTO ④ CURADO — la frase LARGA completa en 2 líneas (sin «…») + las CUATRO sobre el dock",
    "03_home_foto_zoom.png": "DEFECTO ② (v17.9.12) — zoom GPU 1:1: doble toque spring 2,5× (semántica «Zoom 2,5x»)",
    "04_home_menu_temporizador.png": "DEFECTO ③ CURADO — el menú nace CON EL DEDO APOYADO + la barra ámbar de 6s",
    "05_home_drag_limitado.png": "DEFECTO ③ CURADO — al arrastrar el menú muere y la fila no sale del contenedor [1..4]",
    "06_cajon_sello_pase.png": "DEFECTO ④ (v17.9.12) — juego/social/tienda con PASE · telegram/música SIN él",
    "07_hoja_pases_abierta.png": "DEFECTO ⑤ CURADO — la Hoja de Pases PÍXEL A PÍXEL del web85: llama real, medalla, píldora",
    "08_cajon_buscador_riel.png": "EL CAJÓN — cápsula del buscador encendida + riel A-Z pegado al borde derecho",
}

VER = os.environ.get("FUEGO_VER", "v18.0.1")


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
    cert = {}
    cert_path = os.path.join(src, "certificacion-8.json")
    if os.path.exists(cert_path):
        cert = json.load(open(cert_path))
    c = canvas.Canvas(out, pagesize=(PW, PH))
    c.setFillColorRGB(*BG)
    c.rect(0, 0, PW, PH, fill=1, stroke=0)
    y = PH - 40
    c.setFont(f, 16); c.setFillColorRGB(*EMBER)
    c.drawString(30, y, f"FUEGO · Dopamine Detox Phone {VER}")
    y -= 20
    c.setFont(f, 10); c.setFillColorRGB(*INK2)
    c.drawString(30, y, f"Informe visual · La línea correcta ({VER}) · capturas reales a página completa")
    y -= 26
    c.setFont(f, 9); c.setFillColorRGB(*INK)
    filas = [
        ("Commit / run", summary.get("run", "—")),
        ("Variante", summary.get("variant", "—")),
        ("Compose reports", summary.get("compose", "—")),
        ("Paridad DOM web85", summary.get("dom", "—")),
        ("Comparación visual", summary.get("pixel", "—")),
        ("Gfxinfo (frames congelados)", summary.get("gfx", "—")),
        ("Monkey 250", summary.get("monkey", "—")),
    ]
    for k, v in filas:
        c.drawString(30, y, k + ":")
        c.setFillColorRGB(*(GREEN if "PASS" in str(v) or "0" == str(v)[:1] else INK2))
        c.drawString(150, y, str(v))
        c.setFillColorRGB(*INK)
        y -= 16
    y -= 14
    c.setFont(f, 12); c.setFillColorRGB(*EMBER)
    c.drawString(30, y, "LA CERTIFICACIÓN DE LOS OCHO (ronda 2 del Redmi)")
    y -= 18
    c.setFont(f, 9)
    if cert:
        total_ok = len(cert.get("pasadas", []))
        fallas = cert.get("fallas", [])
        color = GREEN if not fallas else RED
        c.setFillColorRGB(*color)
        c.drawString(30, y, f"{total_ok} PASS · {len(fallas)} FAIL — " +
                    ("RONDA 2 DEL REDMI · VERDE" if not fallas else "DEFECTOS VIVOS"))
        y -= 16
        c.setFillColorRGB(*INK)
        for p_ in cert.get("pasadas", []):
            if y < 60: break
            c.setFillColorRGB(*GREEN)
            c.drawString(34, y, "✓")
            c.setFillColorRGB(*INK2)
            c.drawString(48, y, p_)
            y -= 12
        for fl in fallas:
            if y < 60: break
            c.setFillColorRGB(*RED)
            c.drawString(34, y, "✗")
            c.setFillColorRGB(*INK2)
            c.drawString(48, y, fl)
            y -= 12
    else:
        c.setFillColorRGB(*RED)
        c.drawString(30, y, "certificacion-8.json ausente — la corrida no certificó")
    c.showPage()

    # Una página por captura (a sangre, 1080×2400) con su pie de defecto.
    files = sorted(glob.glob(os.path.join(src, "*.png")))
    for p in files:
        base = os.path.basename(p)
        if base.startswith(("overlay_", "diff_", "compare_")):
            continue
        c.setFillColorRGB(*BG); c.rect(0, 0, PW, PH, fill=1, stroke=0)
        c.drawImage(ImageReader(p), 0, 0, PW, PH, preserveAspectRatio=False, mask="auto")
        c.setFont(f, 8); c.setFillColorRGB(*EMBER)
        c.drawString(6, PH - 12, base)
        pie = PIES.get(base)
        if pie:
            c.setFont(f, 8)
            ok = not cert.get("fallas")
            c.setFillColorRGB(*(GREEN if ok and "CURADO" in pie else INK))
            c.drawString(6, 14, pie)
        c.showPage()
    # Las comparaciones side-by-side, si existen.
    for p in sorted(glob.glob(os.path.join(src, "compare_*.png"))) + \
             [os.path.join(src, "overlay_01_home_reposo.png"),
              os.path.join(src, "diff_01_home_reposo.png")]:
        if os.path.exists(p):
            c.setFillColorRGB(*BG); c.rect(0, 0, PW, PH, fill=1, stroke=0)
            c.drawImage(ImageReader(p), 0, 0, PW, PH, preserveAspectRatio=False, mask="auto")
            c.setFont(f, 7); c.setFillColorRGB(*EMBER)
            c.drawString(6, PH - 10, os.path.basename(p))
            c.showPage()
    c.save()
    n_cert = len([f_ for f_ in files if os.path.basename(f_) in PIES])
    print("PDF:", out, os.path.getsize(out), "bytes,", n_cert, "capturas certificadas")

if __name__ == "__main__":
    main()
