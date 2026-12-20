import asyncio
from playwright.async_api import async_playwright

SONDA = r'''(() => {
  var d = document.querySelector('.home-wrap .home-date:not(.ghost)');
  if (!d) return 'no-date';
  var fs = getComputedStyle(d).fontSize;
  var txt = (d.textContent || '').trim();
  var mal = 'OK';
  if (txt.indexOf(' de ') < 0) mal = 'SIN-DE:' + txt;
  else if (fs !== '15px') mal = 'FS:' + fs;
  return mal;
})()'''

async def main():
    with open('flash.out', 'w') as f:
        async with async_playwright() as p:
            nav = await p.chromium.launch()
            ctx = await nav.new_context(viewport={'width':393,'height':800},
                device_scale_factor=2.0, is_mobile=True, locale='es-ES')
            page = await ctx.new_page()
            await page.goto('http://127.0.0.1:8123/', wait_until='domcontentloaded')
            # muestrear CADA FRAME durante 6 s de arranque + 2 pushes
            r = await page.evaluate('''async () => {
              const malos = [];
              let n = 0;
              const check = () => {
                var d = document.querySelector('.home-wrap .home-date:not(.ghost)');
                if (d) {
                  n++;
                  var fs = getComputedStyle(d).fontSize;
                  var txt = (d.textContent || '').trim();
                  if (txt && txt.indexOf(' de ') < 0) malos.push('sin-de@' + txt.slice(0,26));
                  else if (txt && fs !== '15px') malos.push('fs@' + fs + ' «' + txt.slice(0,26) + '»');
                }
                return n;
              };
              const hasta = performance.now() + 6000;
              while (performance.now() < hasta) {
                await new Promise(requestAnimationFrame);
                check();
              }
              // push de número en vivo
              window.__FuegoEnginePush(JSON.stringify({ui:{intensity:'99'}}));
              const hasta2 = performance.now() + 3000;
              while (performance.now() < hasta2) {
                await new Promise(requestAnimationFrame);
                check();
              }
              return {frames: n, malos: malos.slice(0, 12), totalMalos: malos.length};
            }''')
            f.write(repr(r) + '\n')
            await nav.close()

asyncio.run(main())
