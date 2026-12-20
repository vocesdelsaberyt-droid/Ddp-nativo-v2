import asyncio
from playwright.async_api import async_playwright

# Réplica exacta del latido de medición (CasaZonas._kMedir)
K_MEDIR = r'''(function(){
function r(s){var e=document.querySelector(s);if(!e)return'-';
var b=e.getBoundingClientRect();
return Math.round(b.left)+'|'+Math.round(b.top)+'|'+Math.round(b.width)+'|'+Math.round(b.height);}
var n=document.querySelector('.home-fire-num:not(.ghost) .n'),fs='',col='';
try{if(n){var cs=getComputedStyle(n);fs=String(parseFloat(cs.fontSize)||30);col=cs.color||'rgb(255, 138, 31)';}}catch(e){}
var ley='mixto';
try{var s=JSON.parse(localStorage.getItem('fuego_preview_state_r39')||'{}');if(s&&s.colorLaw)ley=String(s.colorLaw);}catch(e){}
return r('.home-clock')+','+r('.home-flame-box')+','+r('.home-fire-num:not(.ghost)').replace('-','0|0|0|0')+'|'+r('.home-fire-num:not(.ghost) .n')+','+r('.home-anchor .anchor-photo[class*="fx-"]')+','+r('.anchor-phrase')+','+r('.home-apps')+','+fs+'|'+col+'|'+ley;
})()'''

async def main():
    with open('zonas.out', 'w') as f:
        async with async_playwright() as p:
            nav = await p.chromium.launch()
            ctx = await nav.new_context(viewport={'width':393,'height':800},
                device_scale_factor=2.0, is_mobile=True, locale='es-ES')
            page = await ctx.new_page()
            await page.goto('http://127.0.0.1:8123/', wait_until='domcontentloaded')
            await page.wait_for_selector('.home-wrap .home-date', timeout=15000)
            # esperar al asentamiento (como _asegurarHomeViva)
            await page.wait_for_timeout(600)
            # simular _medirZonasEstables: dos lecturas iguales = convergencia
            r = await page.evaluate('''async () => {
              const medir = () => {
                function r(s){var e=document.querySelector(s);if(!e)return null;
                  var b=e.getBoundingClientRect();
                  return [Math.round(b.left), Math.round(b.top), Math.round(b.width), Math.round(b.height)];}
                return {
                  clock: r('.home-clock'), flame: r('.home-flame-box'),
                  num: r('.home-fire-num:not(.ghost)'),
                  n: r('.home-fire-num:not(.ghost) .n'),
                  date: r('.home-wrap .home-date:not(.ghost)')
                };
              };
              const t0 = performance.now();
              let candidata = null, intentos = 0, convergio = false;
              for (let i = 0; i < 16; i++) {
                intentos++;
                const z = medir();
                if (z.flame && z.n) {
                  const eq = (a,b) => a && b && a.every((v,k) => Math.abs(v-b[k]) <= 1);
                  if (candidata && eq(candidata.flame, z.flame) && eq(candidata.n, z.n)) {
                    convergio = true;
                    break;
                  }
                  candidata = z;
                }
                await new Promise(res => setTimeout(res, 140));
              }
              return {
                convergio, intentos,
                ms: Math.round(performance.now() - t0),
                zonas: candidata
              };
            }''')
            f.write(repr(r) + '\n')
            await nav.close()

asyncio.run(main())
