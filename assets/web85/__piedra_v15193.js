
<script id="fuego-piedra">(function(){
  if (window.__fuegoPiedra) return; window.__fuegoPiedra = 1;
  try {
    function aplicar(r){
      if (!r) return;
      var s = document.getElementById('fuego-aspecto');
      if (!s){ s = document.createElement('style'); s.id = 'fuego-aspecto';
        (document.head || document.documentElement).appendChild(s); }
      s.textContent = '.anchor-photo img,.anchor-mat img{aspect-ratio:'
        + r + ' !important}';
    }
    try { aplicar(window.localStorage.getItem('fuego.photoAspect')); } catch (e) {}
    document.addEventListener('load', function(ev){
      try {
        var t = ev.target;
        if (!t || t.tagName !== 'IMG') return;
        if (!(t.closest('.anchor-photo') || t.closest('.anchor-mat'))) return;
        if (!t.naturalWidth) return;
        var r = (t.naturalWidth / t.naturalHeight).toFixed(4);
        if (r !== window.localStorage.getItem('fuego.photoAspect')){
          window.localStorage.setItem('fuego.photoAspect', r);
          aplicar(r);
        }
      } catch (e) {}
    }, true);
  } catch (e) {}
  try {
    var css = document.createElement('style');
    css.id = 'fuego-piedra-css';
    css.textContent = 'html.fuego-piedra .f-anim-fade-up{animation:none!important}';
    (document.head || document.documentElement).appendChild(css);
    function clavar(){
      try { document.documentElement.classList.add('fuego-piedra'); } catch (e) {}
    }
    function soltar(){
      try { document.documentElement.classList.remove('fuego-piedra'); } catch (e) {}
    }
    if (document.querySelector('.home-wrap')) clavar();
    var ojo = new MutationObserver(function(muts){
      for (var i = 0; i < muts.length; i++){
        var an = muts[i].addedNodes, rn = muts[i].removedNodes;
        for (var j = 0; j < an.length; j++){
          var n = an[j];
          if (n.nodeType !== 1) continue;
          if ((n.classList && n.classList.contains('home-wrap')) ||
              (n.querySelector && n.querySelector('.home-wrap'))) { clavar(); return; }
        }
        for (var k = 0; k < rn.length; k++){
          var m = rn[k];
          if (m.nodeType !== 1) continue;
          if ((m.classList && m.classList.contains('home-wrap')) ||
              (m.querySelector && m.querySelector('.home-wrap'))) { soltar(); return; }
        }
      }
    });
    ojo.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
  // ────────────────────────────────────────────────────────────
  // v15.19.3 · TERCER CLAVO · EL DÍA CLAVADO. El componente del
  // día re-mide su fontSize en cada montaje y cada medida salía
  // distinta (banco: 22→20→17px) — la fila entera saltaba 3-8px en
  // cada vuelta del cajón (día, llama, número y la foto debajo).
  // La piedra aprende el tamaño ASSENTADO y lo clava con
  // !important al nacer la home; la adaptación vive en la clave
  // (texto del día + ancho del viewport).
  // ────────────────────────────────────────────────────────────
  try {
    function diaEl(){ return document.querySelector('.home-wrap .home-date'); }
    function claveDia(){
      var el = diaEl(); if (!el) return null;
      var t = (el.textContent || '').trim();
      if (!t) return null;
      return 'fuego.fechaFS|' + window.innerWidth + '|' + t;
    }
    function clavarDia(){
      var el = diaEl(); if (!el) return;
      var k = claveDia(); if (!k) return;
      var v = null;
      try { v = window.localStorage.getItem(k); } catch (e) {}
      if (v) el.style.setProperty('font-size', v, 'important');
    }
    function aprenderDia(){
      var el = diaEl(); if (!el) return;
      var k = claveDia(); if (!k) return;
      var ya = null;
      try { ya = window.localStorage.getItem(k); } catch (e) {}
      if (ya) return; // ya hay verdad clavada para hoy y este ancho
      var m1 = getComputedStyle(el).fontSize;
      setTimeout(function(){
        try {
          var el2 = diaEl(); if (!el2) return;
          var m2 = getComputedStyle(el2).fontSize;
          if (m1 === m2) {
            try { window.localStorage.setItem(k, m2); } catch (e) {}
            el2.style.setProperty('font-size', m2, 'important');
          } else {
            // aún se acomodaba: una muestra más, ya en reposo
            setTimeout(function(){
              try {
                var el3 = diaEl(); if (!el3) return;
                var m3 = getComputedStyle(el3).fontSize;
                if (m2 === m3) {
                  try { window.localStorage.setItem(k, m3); } catch (e) {}
                  el3.style.setProperty('font-size', m3, 'important');
                }
              } catch (e) {}
            }, 600);
          }
        } catch (e) {}
      }, 900);
    }
    function naceDia(muts){
      for (var i = 0; i < muts.length; i++){
        var an = muts[i].addedNodes;
        for (var j = 0; j < an.length; j++){
          var n = an[j];
          if (n.nodeType !== 1) continue;
          if ((n.classList && n.classList.contains('home-date')) ||
              (n.querySelector && n.querySelector('.home-date'))) {
            clavarDia(); aprenderDia(); return;
          }
        }
      }
    }
    if (document.querySelector('.home-wrap .home-date')) { clavarDia(); aprenderDia(); }
    var ojoDia = new MutationObserver(naceDia);
    ojoDia.observe(document.documentElement, { childList: true, subtree: true });
  } catch (e) {}
})();</script>