#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Analiza las muestras de medir.py: por cada fase, cuántos valores
DISTINTOS tomó cada elemento (rect y fontSize) DESPUÉS del primer
asentamiento, y la magnitud de los saltos.
"""
import json
import sys

CLAVES = ['date', 'clock', 'col', 'flame', 'num', 'n']


def resumir(medidas, solo_fases=None):
    fases = {}
    for m in medidas:
        f = m['fase']
        if solo_fases and not any(f.startswith(x) for x in solo_fases):
            continue
        fases.setdefault(f, []).append(m)

    print(f'{"fase":<12} {"elem":<6} {"saltos":<28} detalle')
    for f, ms in fases.items():
        # primer asentamiento: descartar primeras 4 muestras (~250ms)
        # salvo en fases de arranque donde se quiere ver TODO
        arranque = f.startswith(('A_', 'C_vuelta', 'D_'))
        if arranque:
            # analizar completo PERO separando: [0..n] montaje y asentamiento
            pass
        for k in CLAVES:
            serie = [(m['t'], tuple(m[k]) if m[k] else None)
                     for m in ms if m.get(k)]
            if not serie:
                continue
            distintos = []
            for t, v in serie:
                if not distintos or distintos[-1][1] != v:
                    distintos.append((t, v))
            if len(distintos) <= 1:
                continue
            # filtrar micro-ruido sub-píxel: valores con misma izquierda+ancho
            significativos = [d for d in distintos]
            if len(significativos) > 1:
                saltos = ' → '.join(
                    f'[{v[0]},{v[1]},{v[2]}]' for _, v in significativos[:6])
                extra = f' (+{len(significativos)-6} más)' \
                    if len(significativos) > 6 else ''
                print(f'{f:<12} {k:<6} {len(significativos):<28} {saltos}{extra}')
        # fontSize del día
        serie_fs = [(m['t'], m.get('fs', '')) for m in ms if m.get('fs')]
        distintos_fs = []
        for t, v in serie_fs:
            if not distintos_fs or distintos_fs[-1][1] != v:
                distintos_fs.append((t, v))
        if len(distintos_fs) > 1:
            saltos = ' → '.join(v for _, v in distintos_fs[:8])
            print(f'{f:<12} {"fs":<6} {len(distintos_fs):<28} {saltos}')
        # texto del día
        serie_tx = [m.get('texto') for m in ms if m.get('texto')]
        if len(set(serie_tx)) > 1:
            print(f'{f:<12} {"texto":<6} {len(set(serie_tx)):<28} '
                  f'{set(serie_tx)}')
        # texto del número
        serie_nn = [m.get('nTxt') for m in ms if m.get('nTxt')]
        if len(set(serie_nn)) > 1:
            print(f'{f:<12} {"nTxt":<6} {len(set(serie_nn)):<28} '
                  f'{set(serie_nn)}')


if __name__ == '__main__':
    datos = json.load(open(sys.argv[1], encoding='utf-8'))
    print('══════ SALTOS DE GEOMETRÍA (cada → es un cambio visible) ══════')
    resumir(datos['muestras'])
    print()
    if datos.get('errores'):
        print('ERRORES:', datos['errores'][:5])
