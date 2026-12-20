#!/usr/bin/env python3
"""Lee el orden real de LAS CUATRO desde un dump de uiautomator.

Cada fila lleva resource-id="home-app-row-N" (testTagsAsResourceId). El
texto de la app vive en un hijo cuya caja está dentro de la fila. Devuelve
la lista de etiquetas en el orden de las filas (["Ajustes","Cámara",...]).
"""
import re


def order(path: str) -> list:
    t = open(path, encoding="utf-8", errors="replace").read()
    rows = {}
    for m in re.finditer(
        r'<node[^>]*resource-id="home-app-row-(\d+)"[^>]*'
        r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t
    ):
        idx = int(m.group(1))
        x1, y1, x2, y2 = map(int, m.groups()[1:])
        rows[idx] = (x1, y1, x2, y2)
    labels = {}
    for m in re.finditer(
        r'<node[^>]*text="([^"]*)"[^>]*'
        r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', t
    ):
        text = m.group(1).strip()
        if not text:
            continue
        x1, y1, x2, y2 = map(int, m.groups()[1:])
        cx, cy = (x1 + x2) // 2, (y1 + y2) // 2
        for idx, (rx1, ry1, rx2, ry2) in rows.items():
            if rx1 <= cx <= rx2 and ry1 <= cy <= ry2:
                labels[idx] = text
                break
    return [labels.get(i, "") for i in sorted(rows)]


if __name__ == "__main__":
    import json
    import sys
    print(json.dumps(order(sys.argv[1]), ensure_ascii=False))
