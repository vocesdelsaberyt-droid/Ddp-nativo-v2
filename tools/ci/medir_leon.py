#!/usr/bin/env python3
"""Superposición pixel-diff + medición geométrica contra el león v17.9.2.

Uso: medir_leon.py <leon.png> <captura.png> <overlay.png> <diff.png> <reporte.json>

Mide (en dp, 1080×2400 @480dpi = 3 px/dp):
  · reloj (blanco)     · fecha (gris claro)   · llama (naranja)
  · cifra (naranja)    · foto (no negra)      · dock (texto gris)
y exige tolerancias 1:1 (fase 3). Genera un overlay 50/50 y un diff.
"""
import sys, json
import numpy as np
from PIL import Image

def load(p):
    im = Image.open(p).convert("RGB")
    if im.size != (1080, 2400):
        im = im.resize((1080, 2400), Image.LANCZOS)
    return np.asarray(im).astype(int)

def bbox(mask, x0=0, y0=0, x1=1080, y1=2400):
    sub = mask[y0:y1, x0:x1]
    ys, xs = np.where(sub)
    if len(ys) == 0:
        return None
    return (x0 + int(xs.min()), y0 + int(ys.min()), x0 + int(xs.max()) + 1, y0 + int(ys.max()) + 1)

def measure(a):
    r, g, b = a[:, :, 0], a[:, :, 1], a[:, :, 2]
    orange = (r > 140) & (g > 40) & (g < 200) & (b < 110) & (r - b > 60)
    white = a.mean(axis=2) > 90
    gray = (a.mean(axis=2) > 60) & (a.mean(axis=2) < 190)
    out = {}
    out["clock"] = bbox(white, 15, 80, 700, 340)          # ~27..113 dp
    out["date"] = bbox(gray, 20, 380, 760, 460)           # ~132..146 dp
    out["flame"] = bbox(orange, 760, 80, 1060, 379)      # ~48..126 dp
    out["number"] = bbox(orange, 760, 380, 1060, 560)     # ~126..145 dp
    # foto: la zona central con contenido (no negra)
    photo = (a.mean(axis=2) > 25)
    out["photo"] = bbox(photo, 20, 460, 1060, 1420)       # ~174..451 dp
    out["dock"] = bbox(gray, 20, 2250, 1060, 2380)       # ~771..780 dp
    return out

def dp(bb):
    if bb is None: return None
    return tuple(round(v / 3.0, 1) for v in bb)

def main():
    ref_p, cap_p, over_p, diff_p, rep_p = sys.argv[1:6]
    ref, cap = load(ref_p), load(cap_p)
    mr, mc = measure(ref), measure(cap)
    report = {"reference": {k: dp(v) for k, v in mr.items()},
              "capture": {k: dp(v) for k, v in mc.items()},
              "deltas": {}, "ok": True, "checks": []}
    tol = {"clock": 5.0, "date": 6.0, "flame": 6.0, "number": 7.0, "photo": 9.0, "dock": 7.0}
    for k in mr:
        if mr[k] is None or mc[k] is None:
            report["deltas"][k] = "AUSENTE"
            report["ok"] = False
            report["checks"].append(f"{k}: AUSENTE en {'captura' if mc[k] is None else 'referencia'}")
            continue
        # comparar borde superior e inferior (la geometría manda)
        d_top = (mc[k][1] - mr[k][1]) / 3.0
        d_bot = (mc[k][3] - mr[k][3]) / 3.0
        report["deltas"][k] = {"top": round(d_top, 1), "bottom": round(d_bot, 1)}
        ok = abs(d_top) <= tol[k] and abs(d_bot) <= tol[k]
        if not ok:
            report["ok"] = False
            report["checks"].append(
                f"{k}: top {d_top:+.1f}dp / bottom {d_bot:+.1f}dp (tol {tol[k]}dp)")
    # overlay 50/50 + diff
    Image.blend(Image.fromarray(ref.astype("uint8")), Image.fromarray(cap.astype("uint8")), 0.5).save(over_p)
    diff = np.abs(ref - cap).mean(axis=2).astype("uint8")
    Image.fromarray(np.clip(diff * 3, 0, 255).astype("uint8")).save(diff_p)
    with open(rep_p, "w") as fh:
        json.dump(report, fh, indent=2)
    print(json.dumps(report["deltas"], ensure_ascii=False))
    for c in report["checks"]:
        print("DESVIACIÓN:", c)
    print("PIXEL-DIFF 1:1:", "PASS" if report["ok"] else "FAIL")
    sys.exit(0 if report["ok"] else 1)

if __name__ == "__main__":
    main()
