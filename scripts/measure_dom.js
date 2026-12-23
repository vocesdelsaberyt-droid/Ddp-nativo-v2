#!/usr/bin/env node
/**
 * FUEGO v18.0.0 · EL MEDIDOR DEL CANON (el carril 0 del modo turbo).
 *
 * Mide el DOM REAL de cada pantalla del web85 original (assets/web85) a
 * 360×800 · DPR 3 — getBoundingClientRect + computedStyle — y guarda el
 * JSON de verdad + la captura a página completa. Esos JSON son las
 * constantes de las pantallas Compose (la misma ley de HomeMetrics.kt)
 * y las capturas son las goldens del banco visual.
 *
 * Uso:
 *   npm i playwright && npx playwright install chromium
 *   node scripts/measure_dom.js --screen hoja_pases --route passes --out parity_specs/hoja_pases.json
 *
 * La navegación: __telar.js expone el telar de la casa; si la ruta no
 * está disponible como hook, el script cae al hash (el modo manual:
 * abrir con un navegador y leer la ruta del telar).
 */
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const args = process.argv.slice(2);
const get = (k, d) => { const i = args.indexOf('--' + k); return i >= 0 ? args[i + 1] : d; };

const screen = get('screen', 'home');
const route = get('route', screen);
const out = get('out', path.join(__dirname, '..', 'parity_specs', `${screen}.json`));
const web85Root = path.resolve(__dirname, '..', 'assets', 'web85');

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({
    viewport: { width: 360, height: 800 },
    deviceScaleFactor: 3,
  });
  page.on('pageerror', e => console.warn('[pageerror]', e.message));
  await page.goto('file://' + path.join(web85Root, 'index.html'));
  await page.waitForTimeout(600);

  // Navegación al estado pedido (hook del telar si existe; hash si no).
  await page.evaluate(r => {
    try {
      if (window.__FUEGO && typeof window.__FUEGO.nav === 'function') window.__FUEGO.nav(r);
      else window.location.hash = '#' + r;
    } catch (e) { console.warn('nav falló:', e.message); }
  }, route);
  await page.waitForTimeout(900);

  const data = await page.evaluate(() => {
    const rect = el => {
      const r = el.getBoundingClientRect();
      return {
        x: +r.x.toFixed(2), y: +r.y.toFixed(2),
        w: +r.width.toFixed(2), h: +r.height.toFixed(2),
        bottom: +r.bottom.toFixed(2), right: +r.right.toFixed(2),
      };
    };
    const style = el => {
      const s = getComputedStyle(el);
      return {
        color: s.color, fontSize: s.fontSize, fontWeight: s.fontWeight,
        letterSpacing: s.letterSpacing, lineHeight: s.lineHeight,
        background: s.backgroundColor, border: s.border,
        borderRadius: s.borderRadius, opacity: s.opacity,
      };
    };
    const nodes = [...document.querySelectorAll('body *')]
      .filter(el => el.children.length === 0 || el.className)
      .slice(0, 500)
      .map(el => ({
        tag: el.tagName.toLowerCase(),
        cls: String(el.className || ''),
        text: (el.textContent || '').trim().slice(0, 120),
        rect: rect(el),
        style: style(el),
      }));
    return {
      viewport: { w: innerWidth, h: innerHeight, dpr: devicePixelRatio },
      url: location.href,
      cssVars: (() => {
        const cs = getComputedStyle(document.documentElement);
        const vars = {};
        for (const name of ['--ink', '--ink2', '--ink3', '--ember', '--gold', '--ash', '--bg', '--surface', '--hairline', '--fp-s']) {
          const v = cs.getPropertyValue(name);
          if (v) vars[name] = v.trim();
        }
        return vars;
      })(),
      elements: nodes,
    };
  });

  fs.mkdirSync(path.dirname(out), { recursive: true });
  fs.writeFileSync(out, JSON.stringify(data, null, 2));
  const png = out.replace(/\.json$/, '.png');
  await page.screenshot({ path: png, fullPage: true });
  console.log('OK', screen, '->', out, '+', png, `(${data.elements.length} nodos)`);
  await browser.close();
})().catch(e => { console.error(e); process.exit(1); });
