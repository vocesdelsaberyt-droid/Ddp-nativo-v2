#!/usr/bin/env python3
"""Side-by-side visual: la casa nativa (izquierda) vs el WebView web85 (derecha).

Uso: comparar_visual.py <dir_capturas> <dir_refs>
Cada pareja produce screenshots/compare_<nombre>.png a 1080×2400 (dos
capturas a media escala) con rótulos, para el informe PDF.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

REFS = {
    "01_home_reposo": ("01 · HOME · REPOSO", "web85 · reposo"),
    "02_home_revelada": ("02 · HOME · REVELADA", "web85 · revelado"),
    "04_home_menu_temporizador": ("04 · MENÚ · TEMPORIZADOR", "web85 · menú"),
    "06_cajon_sello_pase": ("06 · CAJÓN · SELLO PASE", "web85 · cajón"),
    "07_hoja_pases_abierta": ("07 · HOJA DE PASES · NATIVA", "web85 · hoja de pases"),
    "08_cajon_buscador_riel": ("08 · CAJÓN · BUSCADOR + RIEL", "web85 · buscador"),
}


def font(size):
    for p in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
              "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(p, size)
        except Exception:
            continue
    return ImageFont.load_default()


def main(src, refs):
    f = font(22)
    fb = font(26)
    made = []
    for name, (llabel, rlabel) in REFS.items():
        native = os.path.join(src, name + ".png")
        ref = os.path.join(refs, "web85_" + {
            "01_home_reposo": "reposo",
            "02_home_revelada": "revelado",
            "04_home_menu_temporizador": "menu",
            "06_cajon_sello_pase": "cajon",
            "07_hoja_pases_abierta": "hoja_pases",
            "08_cajon_buscador_riel": "cajon_busqueda",
        }[name] + ".png")
        if not os.path.exists(native):
            print("sin captura nativa:", native)
            continue
        if not os.path.exists(ref):
            print("sin referencia web85:", ref)
            continue
        canvas = Image.new("RGB", (1080, 2400), (5, 5, 5))
        for i, (p, label) in enumerate(((native, llabel), (ref, rlabel))):
            im = Image.open(p).convert("RGB")
            im = im.resize((540, 1200), Image.LANCZOS)
            x = i * 540
            canvas.paste(im, (x, 40))
            d = ImageDraw.Draw(canvas)
            d.text((x + 12, 8), label, font=f, fill=(255, 179, 61))
        d = ImageDraw.Draw(canvas)
        d.line([(540, 0), (540, 1240)], fill=(30, 30, 30), width=2)
        out = os.path.join(src, "compare_" + name + ".png")
        canvas.save(out)
        made.append(out)
        print("comparación:", out)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
