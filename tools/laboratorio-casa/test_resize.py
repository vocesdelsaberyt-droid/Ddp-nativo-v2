import asyncio
from playwright.async_api import async_playwright

async def main():
    with open('resize.out', 'w') as f:
        async with async_playwright() as p:
            nav = await p.chromium.launch()
            ctx = await nav.new_context(viewport={'width':393,'height':800},
                device_scale_factor=2.0, is_mobile=True, locale='es-ES')
            page = await ctx.new_page()
            await page.goto('http://127.0.0.1:8123/', wait_until='domcontentloaded')
            await page.wait_for_selector('.home-wrap .home-date', timeout=15000)
            await page.wait_for_timeout(3000)
            antes = await page.evaluate('''() => ({
              fs: getComputedStyle(document.querySelector('.home-wrap .home-date:not(.ghost)')).fontSize,
              txt: document.querySelector('.home-wrap .home-date:not(.ghost)').textContent.trim(),
            })''')
            # redimensionar la ventana (criterio: cambio de tamaño)
            await page.set_viewport_size({'width': 360, 'height': 780})
            await page.wait_for_timeout(1800)
            mid = await page.evaluate('''() => ({
              fs: getComputedStyle(document.querySelector('.home-wrap .home-date:not(.ghost)')).fontSize,
              txt: document.querySelector('.home-wrap .home-date:not(.ghost)').textContent.trim(),
            })''')
            # estabilidad tras el resize: 2 s de frames
            r = await page.evaluate('''async () => {
              const vistos = new Set();
              const hasta = performance.now() + 2000;
              while (performance.now() < hasta) {
                await new Promise(requestAnimationFrame);
                var d = document.querySelector('.home-wrap .home-date:not(.ghost)');
                if (d) vistos.add(getComputedStyle(d).fontSize + '|' + (d.textContent||'').trim().slice(0,26));
              }
              return [...vistos];
            }''')
            f.write(f'antes(393px): {antes}\n'.replace('{','').replace('}','')
                   + f'después(360px): {mid}\n'.replace('{','').replace('}','')
                   + f'valores durante 2s tras resize: {r}\n')
            await nav.close()

asyncio.run(main())
