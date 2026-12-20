#!/usr/bin/env python3
"""Simulación fiel del algoritmo de RescueCode (v16.1.1 corregido).
Reproduce en Python: _b32 (32 símbolos únicos), _aBase32/_deBase32 (5 bits),
_crc32 (IEEE 802.3) y el empaquetado del check (2×5 bits). Verifica:
 1. Round-trip exacto para cargas realistas (payloads comprimidos zlib).
 2. Alfabeto sin duplicados y longitud 32.
 3. Detección de un símbolo corrupto (checksum delata).
 4. El ALgoritmo VIEJO (v15.9.3) falla el round-trip (contraste)."""
import zlib, json, random, string

B32 = 'ABCDEFGHJKMNPQRSTUVWXYZ023456789'

def crc32(data: bytes) -> int:
    return zlib.crc32(data) & 0xFFFFFFFF

def a_base32(data: bytes) -> str:
    out, bits, acc = [], 0, 0
    for b in data:
        acc = (acc << 8) | b
        bits += 8
        while bits >= 5:
            bits -= 5
            out.append(B32[(acc >> bits) & 31])
    if bits > 0:
        out.append(B32[(acc << (5 - bits)) & 31])
    return ''.join(out)

def de_base32(s: str) -> bytes:
    out, bits, acc = bytearray(), 0, 0
    for c in s:
        i = B32.index(c)
        acc = (acc << 5) | i
        bits += 5
        if bits >= 8:
            bits -= 8
            out.append((acc >> bits) & 0xFF)
    return bytes(out)

def check_chars(data: bytes) -> str:
    crc = crc32(data) & 0x3FF
    return B32[(crc >> 5) & 31] + B32[crc & 31]

# ── 1 y 2: alfabeto ──
assert len(B32) == 32, 'alfabeto != 32'
assert len(set(B32)) == 32, 'alfabeto con duplicados'
print('OK alfabeto: 32 símbolos únicos, incluye 0 pero no 1/I/L/O')

# ── 3: round-trip sobre cargas realistas ──
random.seed(161100)
fallos = 0
for n in range(300):
    mapa = {f'fuego.clave_{i}': random.randint(0, 100) for i in range(random.randint(5, 60))}
    mapa['pro_until_iso'] = '2027-01-30T00:00:00.000'
    mapa['vibration_intensity'] = 'media'
    mapa['__v'] = 161100
    payload = zlib.compress(json.dumps(mapa).encode(), 9)
    datos = a_base32(payload)
    crudo = datos + check_chars(payload)
    codigo = 'FUEGO' + '-'.join(crudo[i:i+5] for i in range(0, len(crudo), 5))
    # importar: limpiar, separar, decodificar, validar
    limpio = codigo.replace('-', '').strip()
    crudo2 = limpio[5:]
    d2, ch2 = crudo2[:-2], crudo2[-2:]
    bytes2 = de_base32(d2)
    if bytes2 != payload or check_chars(bytes2) != ch2:
        fallos += 1
print(f'OK round-trip: {300-fallos}/300 códigos intactos (fallos: {fallos})')
assert fallos == 0

# ── 4: corrupción detectada ──
detectadas = 0
pruebas = 200
for _ in range(pruebas):
    payload = zlib.compress(json.dumps({f'fuego.k{i}': i for i in range(40)}).encode(), 9)
    crudo = a_base32(payload) + check_chars(payload)
    pos = random.randrange(len(crudo))
    simbolo = crudo[pos]
    reemplazo = random.choice([c for c in B32 if c != simbolo])
    corrupto = crudo[:pos] + reemplazo + crudo[pos+1:]
    d2, ch2 = corrupto[:-2], corrupto[-2:]
    try:
        if check_chars(de_base32(d2)) != ch2:
            detectadas += 1
    except ValueError:
        detectadas += 1
print(f'OK detección de corrupción: {detectadas}/{pruebas} símbolos cambiados delatados por el checksum')

# ── 5: contraste con el algoritmo viejo (v15.9.3) ──
VIEJO = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789WX'  # 33 símbolos, W/X duplicados
def a_base32_viejo(data):
    out, bits, acc = [], 0, 0
    for b in data:
        acc = (acc << 8) | b; bits += 8
        while bits >= 5:
            bits -= 5
            out.append(VIEJO[(acc >> bits) & 31])
    if bits > 0:
        out.append(VIEJO[(acc << (5 - bits)) & 31])
    return ''.join(out)
def de_base32_viejo(s):
    out, bits, acc = bytearray(), 0, 0
    for c in s:
        i = VIEJO.index(c)
        acc = (acc << 5) | i; bits += 5
        if bits >= 8:
            bits -= 8
            out.append((acc >> bits) & 0xFF)
    return bytes(out)
rotos = 0
for _ in range(300):
    payload = zlib.compress(json.dumps({f'fuego.k{i}': i for i in range(random.randint(20, 90))}).encode(), 9)
    if de_base32_viejo(a_base32_viejo(payload)) != payload:
        rotos += 1
print(f'CONTRASTE: algoritmo viejo v15.9.3 corrompe {rotos}/300 códigos (el corregido: 0/300)')
print('RESULTADO: algoritmo v16.1.1 VERIFICADO — round-trip exacto y checksum honesto.')
