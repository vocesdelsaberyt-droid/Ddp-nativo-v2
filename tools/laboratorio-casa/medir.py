#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
LABORATORIO DE LA CASA · sonda de geometría.
Mide en píxeles reales (Chromium headless, 393×800, DPR 2 — un móvil
de gama media-alta) la trayectoria de:
  · el día      (.home-date): rect + fontSize computado
  · el reloj    (.home-clock) y su columna (.home-clock-col)
  · el fuego    (.home-flame-box, .home-fire-num, .n)
Fases del experimento:
  A · arranque en frío        → 7 s de muestreo a 60 Hz
  B · cambio de número        → 45→50→76→77→99→100 (push del motor)
  C · ir al cajón y volver    → re-montaje de la home (el caso del
        «al volver de una app enemiga»)
  D · cambio de voz          → Rajdhani → Sora (la denuncia r127)
Salida: JSON con TODAS las muestras + resumen de saltos.
Uso: medir.py <url> <salida.json>
"""
import asyncio
import json
import sys

from playwright.async_api import async_playwright

SONDA = r'''(function(){
  function r(s){var e=document.querySelector(s);if(!e)return null;
    var b=e.getBoundingClientRect();
    return [Math.round(b.left*10)/10, Math.round(b.top*10)/10,
            Math.round(b.width*10)/10, Math.round(b.height*10)/10];}
  var fecha=document.querySelector('.home-wrap .home-date');
  var fs='';
  try{fs=fecha?getComputedStyle(fecha).fontSize:'';}catch(e){}
  return JSON.stringify({
    t: Math.round(performance.now()),
    date: fecha ? r('.home-wrap .home-date') : null,
    fs: fs,
    texto: fecha ? (fecha.textContent||'').trim() : null,
    clock: r('.home-wrap .home-clock'),
    col:   r('.home-wrap .home-clock-col'),
    flame: r('.home-wrap .home-flame-box'),
    num:   r('.home-wrap .home-fire-num:not(.ghost)'),
    n:     r('.home-wrap .home-fire-num:not(.ghost) .n'),
    nTxt:  (function(){var e=document.querySelector(
        '.home-wrap .home-fire-num:not(.ghost) .n');
        return e?(e.textContent||'').trim():null;})()
  });
})()'''

PUSH = r'''(function(v){
  try{
    var s=JSON.parse(localStorage.getItem('fuego_preview_state_r39')||'{}');
    s.intensity=String(v);
    localStorage.setItem('fuego_preview_state_r39',JSON.stringify(s));
  }catch(e){}
  try{
    if(window.__FuegoEnginePush){window.__FuegoEnginePush(
      JSON.stringify({intensity:String(v)}));return 'push';}
  }catch(e){}
  // respaldo: el parcheo en vivo del telar
  try{
    var el=document.querySelector('[data-telar="num"] .n');
    if(el){el.textContent=String(v);el.setAttribute('data-n',String(v));}
    return 'dom';
  }catch(e){}
  return 'no';
})('''


async def muestrear(page, etiqueta, segundos, out):
    page.on('console', lambda m: out.setdefault('consola', []).append(
        f'{etiqueta}: {m.text[:160]}') if m.type == 'error' else None)
    fin = (await page.evaluate('performance.now()')) + segundos * 1000
    while True:
        ahora = await page.evaluate('performance.now()')
        if ahora >= fin:
            break
        try:
            crudo = await page.evaluate(SONDA)
            m = json.loads(crudo)
            m['fase'] = etiqueta
            out['muestras'].append(m)
        except Exception as e:
            msg = str(e)
            # navegación/reinicio del contexto: se acaba la fase
            if 'destroyed' in msg or 'navigation' in msg.lower():
                return
            out.setdefault('errores', []).append(f'{etiqueta}: {msg[:120]}')
        await page.wait_for_timeout(50)


async def main():
    url = sys.argv[1]
    salida = sys.argv[2]
    out = {'muestras': [], 'errores': []}
    async with async_playwright() as p:
        navegador = await p.chromium.launch()
        ctx = await navegador.new_context(
            viewport={'width': 393, 'height': 800},
            device_scale_factor=2.0,
            is_mobile=True, has_touch=True,
            locale='es-ES',
        )
        page = await ctx.new_page()
        await page.goto(url, wait_until='domcontentloaded')
        try:
            await page.wait_for_selector('.home-wrap .home-date',
                                        timeout=15000)
        except Exception:
            out['errores'].append('home-date NUNCA apareció')
        await muestrear(page, 'A_arranque', 7, out)

        # ── B · cambios de número (la denuncia del fuego) ──
        for v in (50, 76, 77, 99, 100):
            await page.evaluate(
                'v => { try {'
                'var s=JSON.parse(localStorage.getItem('
                "'fuego_preview_state_r39')||'{}');"
                's.intensity=String(v);'
                'localStorage.setItem('
                "'fuego_preview_state_r39',JSON.stringify(s));"
                '} catch(e){}'
                'try { if (window.__FuegoEnginePush) {'
                'window.__FuegoEnginePush(JSON.stringify({intensity:String(v)}));'
                'return "push"; } } catch(e){}'
                'try { var el=document.querySelector('
                "'[data-telar=\"num\"] .n');"
                'if (el) { el.textContent=String(v);'
                'el.setAttribute("data-n",String(v)); return "dom"; } }'
                'catch(e){}'
                'return "no"; }', v)
            await muestrear(page, f'B_num_{v}', 2.2, out)

        # ── C · abrir la hoja de pases y volver (re-montaje) ──
        try:
            await page.evaluate(
                "window.__FuegoNav ? window.__FuegoNav('passes') : null")
        except Exception:
            pass
        await muestrear(page, 'C_hoja', 2.0, out)
        await page.evaluate(
            "window.__FuegoNav ? window.__FuegoNav('home') : null")
        await muestrear(page, 'C_vuelta', 7, out)

        # ── D · cambio de voz (Rajdhani → Sora) ──
        try:
            await page.evaluate(
                "try{var s=JSON.parse(localStorage.getItem("
                "'fuego_preview_state_r39')||'{}');s.voice='sora';"
                "localStorage.setItem('fuego_preview_state_r39',"
                "JSON.stringify(s));}catch(e){}")
            await page.reload(wait_until='domcontentloaded')
            try:
                await page.wait_for_selector('.home-wrap .home-date',
                                            timeout=15000)
            except Exception:
                out['errores'].append('D: home-date no reapareció')
        except Exception:
            pass
        await muestrear(page, 'D_sora', 7, out)

        await navegador.close()

    with open(salida, 'w', encoding='utf-8') as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
    n = len(out['muestras'])
    print(f'{n} muestras · {len(out.get("errores", []))} errores')
    for e in out.get('errores', [])[:5]:
        print('  ERROR:', e)


asyncio.run(main())
