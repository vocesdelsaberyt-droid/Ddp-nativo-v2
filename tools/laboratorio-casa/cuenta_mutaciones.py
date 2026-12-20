import asyncio
from playwright.async_api import async_playwright

async def main():
    with open('mut.out', 'w') as f:
        async with async_playwright() as p:
            nav = await p.chromium.launch()
            ctx = await nav.new_context(viewport={'width':393,'height':800}, locale='es-ES')
            page = await ctx.new_page()
            await page.goto('http://127.0.0.1:8123/', wait_until='domcontentloaded', timeout=30000)
            await page.wait_for_timeout(500)
            r = await page.evaluate('''() => new Promise(res => {
              var n = 0, atributos = {};
              var o = new MutationObserver(muts => {
                for (const m of muts) {
                  n += muts.length;
                  if (m.type === 'attributes') {
                    var el = m.target;
                    var cls = (el.className && String(el.className).slice(0,30)) || el.nodeName;
                    atributos[cls + ':' + m.attributeName] = (atributos[cls + ':' + m.attributeName]||0)+1;
                  }
                }
              });
              o.observe(document.body, {childList:true, subtree:true, characterData:true, attributes:true});
              var t0 = Date.now();
              setTimeout(() => {
                o.disconnect();
                res({segundos: (Date.now()-t0)/1000, mutaciones: n, top: Object.entries(atributos).sort((a,b)=>b[1]-a[1]).slice(0,8)});
              }, 3000);
            })''')
            f.write(repr(r) + '\n')
            await nav.close()

asyncio.run(main())
