#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
LABORATORIO DE LA CASA · servidor fiel.
Replica EXACTA de la inyección de casa_server.dart (_serveIndex):
  pulso + <script>__FUEGO_BOOT__</script> + telar + piedra + aliento
sirviendo cualquier raíz web85. Uso:
  python3 servir_casa.py <raíz_web85> <puerto>
La piedra/pulso/aliento se extraen VERBATIM del Dart para fidelidad.
"""
import json
import re
import sys
from http.server import HTTPServer, SimpleHTTPRequestHandler
from pathlib import Path

DART = Path('/home/z/my-project/work/opcalidad/workspace/lib/casa/casa_server.dart')

# ── extracción verbatim de los literales Dart (triple comilla) ──
def extraer(nombre):
    m = re.search(
        r"const %s = '''(.*?)''';" % nombre,
        DART.read_text(encoding='utf-8'),
        re.S)
    if not m:
        raise SystemExit('no pude extraer %s del Dart' % nombre)
    return m.group(1)

PULSO = extraer('pulso')
PIEDRA = extraer('piedra')
ALIENTO = extraer('aliento')

# BOOT realista (mismo shape que CasaEstado.buildBoot + bridge.appsJson)
BOOT = {
    "state": {
        "intensity": "45", "streakDays": "12", "passesLeft": 3,
        "passesTotal": 5, "passMinutes": 5, "socialPase": True,
        "walledApps": [], "tollApps": ["com.zhiliaoapp.musically",
                                        "com.google.android.youtube"],
        "monkUsed": False, "passOpen": None,
        "favApps": ["WhatsApp", "Cámara", "Teléfono"],
        "phrase": "La mitad de lo que haces hoy no importa.",
        "photoUrl": "", "rankName": "FUEGO", "rankColor": "#FF8A1F",
        "nextRankName": "INFERNO", "nextRankColor": "#FFD24A",
        "flotanteFrase": "con", "recompensaModo": "tour",
        "desbloqueoVuelo": "abajo", "fotoZoom": "zoom", "forjaVista": "galeria",
        "notifVuelo": "on", "horaArranque": "08:14",
        "fechaArranque": "jueves, 10 de diciembre",
    },
    "apps": json.dumps([
        {"pkg": "com.google.android.youtube", "label": "YouTube",
         "sys": 0, "fav": 0},
        {"pkg": "com.zhiliaoapp.musically", "label": "TikTok", "sys": 0,
         "fav": 0},
        {"pkg": "com.whatsapp", "label": "WhatsApp", "sys": 0, "fav": 1},
    ]),
    "dnd": "0",
    "perms": {"overlay": "0", "usage": "0"},
    "nube": None,
}

INDEX_CACHE = {}

def index_de(root: Path) -> bytes:
    if root in INDEX_CACHE:
        return INDEX_CACHE[root]
    html = (root / 'index.html').read_text(encoding='utf-8')
    telar = (root / '__telar.js').read_text(encoding='utf-8')
    inject = (PULSO + '<script>window.__FUEGO_BOOT__ = '
              + json.dumps(BOOT, ensure_ascii=False)
              + ';</script><script>' + telar + '</script>'
              + PIEDRA + ALIENTO)
    reescrito = html.replace('<head>', '<head>' + inject, 1)
    b = reescrito.encode('utf-8')
    INDEX_CACHE[root] = b
    return b

ROOT = Path(sys.argv[1]).resolve()
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 8123


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=str(ROOT), **kw)

    def log_message(self, *a):  # silencio
        pass

    def do_GET(self):
        if self.path in ('/', '/index.html', '/?'):
            body = index_de(ROOT)
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
            return
        return super().do_GET()


if __name__ == '__main__':
    print('casa servida en http://127.0.0.1:%d desde %s' % (PORT, ROOT))
    HTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
