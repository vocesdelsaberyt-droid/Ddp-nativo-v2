import asyncio
from playwright.async_api import async_playwright

async def main():
    with open('tiktok.out', 'w') as f:
        async with async_playwright() as p:
            nav = await p.chromium.launch()
            ctx = await nav.new_context(viewport={'width':393,'height':800},
                device_scale_factor=2.0, is_mobile=True, locale='es-ES')
            page = await ctx.new_page()
            await page.goto('http://127.0.0.1:8123/', wait_until='domcontentloaded')
            await page.wait_for_selector('.home-wrap', timeout=15000)
            await page.wait_for_timeout(2500)
            # Abrir la hoja y vigilar CADA FRAME si aparece TIKTOK en cualquier sitio
            r = await page.evaluate('''async () => {
              const vistos = new Set();
              let frames = 0, tiktokFrames = 0, ejemplos = [];
              const t0 = performance.now();
              window.__FuegoNav('passes');
              while (performance.now() - t0 < 3000) {
                await new Promise(requestAnimationFrame);
                frames++;
                const mal = [];
                if ((document.querySelector('.passes .pa-app')||{}).textContent !== undefined) {
                  const pa = document.querySelector('.passes .pa-app');
                  if (pa && (pa.textContent||'').trim() === 'TIKTOK') mal.push('pa-app');
                }
                const k = document.querySelector('.pa-entrega-kicker');
                if (k && (k.textContent||'').trim() === 'TIKTOK') mal.push('kicker');
                if (mal.length) { tiktokFrames++; if (ejemplos.length < 3) ejemplos.push(mal.join('+')); }
                if (document.querySelector('.passes')) {
                  const pa2 = document.querySelector('.passes .pa-app');
                  if (pa2) vistos.add('pa-app=' + (pa2.textContent||'').trim());
                }
              }
              return { frames, tiktokFrames, ejemplos, textos: [...vistos] };
            }''')
            f.write(repr(r) + '\n')
            await nav.close()

asyncio.run(main())
