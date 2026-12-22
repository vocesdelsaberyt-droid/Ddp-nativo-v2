#!/usr/bin/env python3
"""PARIDAD DOM — la casa nativa contra el DOM web85 medido a 360×800.

Uso: comparar_dom.py <captura.xml> <salida.json>

El emulador corre a 1080×2400 @480dpi = 360×800dp = 3 px/dp. El script lee
las cajas de uiautomator (testTagsAsResourceId) y las compara con las
medidas del DOM (HomeMetrics.kt, Playwright/Chromium @360×800 DPR3).
Tolerancia: 3dp (9px) — el redondeo de uiautomator y las cajas de texto.
Falla (exit 1) si la frase pisa la foto, si la cuarta fila se cae del dock
o si la fecha y 45/100 no comparten línea base.
"""
import json
import re
import sys

PXDP = 3.0
TOL_DP = 3.0


def bounds(path: str, rid: str):
    t = open(path, encoding="utf-8", errors="replace").read()
    m = re.search(
        r'<node[^>]*resource-id="' + re.escape(rid) + r'"[^>]*'
        r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t
    )
    if not m:
        return None
    x1, y1, x2, y2 = map(int, m.groups())
    return {"x": x1 / PXDP, "y": y1 / PXDP, "w": (x2 - x1) / PXDP, "h": (y2 - y1) / PXDP,
            "bottom": y2 / PXDP, "right": x2 / PXDP}


def text_bounds(path: str, text: str):
    t = open(path, encoding="utf-8", errors="replace").read()
    # el texto exacto (no contiene): la fecha completa o la cifra
    pat = (r'<node[^>]*text="' + re.escape(text) + r'"[^>]*'
           r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"')
    m = re.search(pat, t)
    if not m:
        return None
    x1, y1, x2, y2 = map(int, m.groups())
    return {"x": x1 / PXDP, "y": y1 / PXDP, "w": (x2 - x1) / PXDP, "h": (y2 - y1) / PXDP,
            "bottom": y2 / PXDP, "right": x2 / PXDP}


def date_bounds(path: str):
    t = open(path, encoding="utf-8", errors="replace").read()
    # la fecha de la casa: MAYÚSCULAS, «DÍA, N DE MES»
    for m in re.finditer(
        r'<node[^>]*text="([A-ZÁÉÍÓÚÜÑ]+, \d+ DE [A-ZÁÉÍÓÚÜÑ]+)"[^>]*'
        r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t
    ):
        x1, y1, x2, y2 = map(int, m.groups()[1:])
        return {"text": m.group(1), "y": y1 / PXDP, "bottom": y2 / PXDP,
                "x": x1 / PXDP, "w": (x2 - x1) / PXDP, "h": (y2 - y1) / PXDP}
    return None


def close(a, b, tol=TOL_DP):
    return abs(a - b) <= tol


def main():
    path, out = sys.argv[1], sys.argv[2]
    checks = []

    def check(name, ok, detail):
        checks.append({"name": name, "ok": bool(ok), "detail": detail})

    photo = bounds(path, "anchor-photo")
    phrase = bounds(path, "anchor-phrase")
    dock = bounds(path, "home-dock")
    divider = bounds(path, "home-divider-up")
    rows = [bounds(path, f"home-app-row-{i}") for i in range(4)]
    date = date_bounds(path)
    # v17.9.12-r35 · EL 45 SE MIDE POR SU CAJA (home-fire-number): el nodo
    # de texto «45» es el párrafo interior y SANGRA hasta la divisoria — la
    # misma cura que certificar_8.py aplicó en r23. La caja testTag mide lo
    # que el DOM mide; el texto queda de respaldo si el testTag faltara.
    num = bounds(path, "home-fire-number") or text_bounds(path, "45")
    # v17.9.13 · EL RELOJ Y LA FECHA (defecto ① del Redmi): la caja del reloj
    # termina al menos 4dp ANTES de que nazca la fecha — jamás la pisa.
    clock = bounds(path, "home-clock-time")
    date_tag = bounds(path, "home-date")
    # v17.9.13 · LA FRASE LARGA, COMPLETA EN 2 LÍNEAS (defecto ④): la caja
    # del Text de la frase mide ~50dp (2 líneas de 25,06) — nunca 1 línea.
    frase_txt = text_bounds(path, "NO APAGARÉ MI FUEGO INTERIOR POR UNA DISTRACCIÓN")

    check("foto_existe", photo is not None, photo)
    check("frase_existe", phrase is not None, phrase)
    check("dock_existe", dock is not None, dock)
    check("divisoria_existe", divider is not None, divider)
    check("cuatro_filas_existen", all(r is not None for r in rows), [r is not None for r in rows])
    check("reloj_existe", clock is not None, clock)
    check("fecha_tag_existe", date_tag is not None, date_tag)
    check("frase_larga_existe", frase_txt is not None, frase_txt)

    if photo and phrase:
        check(
            "frase_debajo_de_la_foto",
            phrase["y"] >= photo["bottom"] - TOL_DP,
            f"frase.top={phrase['y']:.1f}dp · foto.bottom={photo['bottom']:.1f}dp",
        )
        check(
            "hueco_de_frase_reservado",
            close(phrase["h"], 68.41, 4.0),
            f"frase.h={phrase['h']:.1f}dp (esperado 68.41)",
        )
        check(
            "foto_330x291",
            close(photo["w"], 330.7, 4.0) and close(photo["h"], 291.47, 4.0),
            f"foto={photo['w']:.1f}x{photo['h']:.1f}dp (esperado 330.7x291.47)",
        )
    if rows[3] and dock:
        check(
            "cuarta_fila_sobre_el_dock",
            rows[3]["bottom"] <= dock["y"] + TOL_DP,
            f"fila4.bottom={rows[3]['bottom']:.1f}dp · dock.top={dock['y']:.1f}dp",
        )
    for i, r in enumerate(rows):
        if r:
            check(
                f"fila_{i + 1}_46_47",
                close(r["h"], 46.47, 4.0),
                f"fila{i + 1}.h={r['h']:.1f}dp (esperado 46.47)",
            )
    if date and num:
        check(
            "fecha_y_numero_misma_linea",
            abs(date["bottom"] - num["bottom"]) <= TOL_DP,
            f"fecha.bottom={date['bottom']:.1f}dp · 45.bottom={num['bottom']:.1f}dp",
        )
    if divider and date and num:
        # v17.9.12 · EL DEFECTO ① DEL REDMI: la divisoria respira con el
        # aire EXACTO del DOM (7,34dp la fecha · 6,42dp el 45/100) — el
        # mandato del Director exige jamás menos de 4dp.
        aire_f = divider["y"] - date["bottom"]
        aire_n = divider["y"] - num["bottom"]
        check(
            "fecha_sobre_divisoria_4dp",
            aire_f >= 4.0,
            f"aire fecha={aire_f:.1f}dp (mínimo 4)",
        )
        check(
            "numero_sobre_divisoria_4dp",
            aire_n >= 4.0,
            f"aire 45/100={aire_n:.1f}dp (mínimo 4)",
        )
        check(
            "aire_fecha_dom_7_34",
            abs(aire_f - 7.34) <= 2.0,
            f"aire fecha={aire_f:.1f}dp (el DOM mide 7.34)",
        )
        check(
            "aire_numero_dom_6_42",
            abs(aire_n - 6.42) <= 2.0,
            f"aire 45/100={aire_n:.1f}dp (el DOM mide 6.42)",
        )

    # v17.9.13 · EL RELOJ JAMÁS PISA LA FECHA (defecto ① del Redmi): el
    # mandato del Director — clockBounds.bottom <= dateBounds.top − 4dp.
    if clock and date_tag:
        aire_reloj = date_tag["y"] - clock["bottom"]
        check(
            "reloj_4dp_sobre_la_fecha",
            aire_reloj >= 4.0,
            f"aire reloj→fecha={aire_reloj:.1f}dp (mínimo 4)",
        )
    # v17.9.13 · LA FRASE LARGA VIVE EN 2 LÍNEAS (defecto ④): su caja de
    # texto mide ~50dp; con el «…» de una línea mediría 25dp.
    if frase_txt:
        check(
            "frase_larga_dos_lineas",
            frase_txt["h"] >= 45.0,
            f"caja de la frase={frase_txt['h']:.1f}dp (2 líneas ≈ 50,12)",
        )

    ok = all(c["ok"] for c in checks)
    report = {"captura": path, "px_por_dp": PXDP, "tolerancia_dp": TOL_DP,
              "ok": ok, "checks": checks}
    json.dump(report, open(out, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    for c in checks:
        print(("PASS " if c["ok"] else "FAIL ") + c["name"] + " · " + str(c["detail"]))
    print("DOM PARIDAD:", "PASS" if ok else "FAIL")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
