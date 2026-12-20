/* ════════════════════════════════════════════════════════════════
   FUEGO · FLAMA.JS v2 — EL FUEGO DE VERDAD, NÍTIDO · v14.21.0
   ────────────────────────────────────────────────────────────────
   El motor de la llama de la HOME SCREEN — puerto 1:1 de
   fire_indicator.dart, extraído VERBATIM del chunk de la casa
   (9e5a232613b6633b.r85.js, componente w). El renderizador no se
   reinterpreta: mismas lenguas, mismos halos, mismas brasas,
   mismas paletas, mismo latido.

   LA VENTANA JUSTA (lo nuevo de la v2):
   En la home, la llama vive en un canvas de 500 px lógicos y su
   halo respira alrededor. En miniatura (27 px) ese canvas era
   borroso en pantallas de alta densidad (re-escalado ×2,75) y
   caro de pintar (500×577 limpiados 60 veces por segundo y por
   llama). La v2 dibuja EL MISMO cuerpo en una ventana ajustada
   a la medida: lienzo = ventana × dpr real (nítido al 100%) y
   latido a 48 fps. El motor es el de siempre; la ventana, la
   justa.

   Uso:
     FUEGO_FLAMA.montar(host, {
       evolution: .48,          // 0..1  (fuego−coste)/100
       width: 27, height: 36,   // la ventana de la llama (CSS px)
       seed: 7,                 // la misma semilla que la home
       palette: null,           // null = la escala C de la casa
       law: 'zip',              // colorLaw del estado
       mode: 'tight',           // 'tight' (miniaturas) | 'full'
       fps: 48                  // el latido (24..60)
     })  →  { set(nivel), stop(), box }
   ════════════════════════════════════════════════════════════════ */
(function () {
  'use strict';
  if (window.FUEGO_FLAMA && window.FUEGO_FLAMA.v2) return; // idempotente

  /* ── 1 · EL SISTEMA DE COLOR — verbatim de la casa ────────── */
function r(e){let a=parseInt(e.slice(1),16);return[a>>16&255,a>>8&255,255&a]}function n(e,a,s){let l=r(e),n=r(a);return`rgb(${Math.round(l[0]+(n[0]-l[0])*s)},${Math.round(l[1]+(n[1]-l[1])*s)},${Math.round(l[2]+(n[2]-l[2])*s)})`}let t={core:"#FFF3D6",innerHot:"#FFD166",mid:"#FFB53D",outer:"#A8690F",glow:"rgba(255,209,102,0.42)",spark:"#FFE080"},i={core:"#FFB74D",innerHot:"#FF6B4A",mid:"#B54545",outer:"#7A1604",glow:"rgba(181,69,69,0.38)",spark:"#FFB74D"},o=(e,a,s)=>Math.max(a,Math.min(s,e));function c(e){let[a,s,l]=r(e).map(e=>e/255),n=Math.max(a,s,l),t=Math.min(a,s,l),i=(n+t)/2;if(n===t)return[0,0,i];let o=n-t;return[60*(n===a?(s-l)/o+6*(s<l):n===s?(l-a)/o+2:(a-s)/o+4),i>.5?o/(2-n-t):o/(n+t),i]}function d(e,a,s){let l=(1-Math.abs(2*s-1))*a,r=(e%360+360)%360/60,n=l*(1-Math.abs(r%2-1)),[t,i,c]=r<1?[l,n,0]:r<2?[n,l,0]:r<3?[0,l,n]:r<4?[0,n,l]:r<5?[n,0,l]:[l,0,n],d=s-l/2,m=e=>Math.round(255*o(e+d,0,1)).toString(16).padStart(2,"0");return`#${m(t)}${m(i)}${m(c)}`}let m=new Map;function u(e){let a=m.get(e);if(a)return a;let[s,l,r]=c(e),n={core:d(s,.55*l,o(r+(.92-r)*.9,0,.97)),innerHot:d(s,o(l,.55,1),o(r,.42,.68)),mid:d(s,o(l+.08,0,1),o(r-.14,.18,.5)),outer:d(s,o(l+.05,0,1),o(r-.34,.06,.24)),glow:g(e,.38),spark:d(s,.8*l,o(r+.18,0,.9))};return m.set(e,n),n}let h=["#E0421B","#FF6A1A","#FF8A1F","#FFB53D","#7AC8FF"],p=["#7AC8FF","#FFB53D","#FF8A1F","#FF6A1A","#E0421B"],x=[[0,"#4A2A12"],[20,"#94401A"],[50,"#FF8A1F"],[72,"#FF4E14"],[86,"#E0421B"],[90,"#FFF1B0"],[100,"#7AC8FF"]];function f(e){return"custom"===e.auraFenix?e.auraColor??"#FF8A1F":"aura"===e.auraFenix?"#FFD166":"rescoldo"===e.auraFenix?"#FF6B4A":e.premium&&e.premiumFlame?e.premiumFlame:null}function j(e){let[a,s,l]=c(e);return d(a,o(s+.12,.8,1),o(l-.02,.5,.62))}function v(e){let[a,s,l]=c(e);return[d(a,Math.min(1,s+.08),.34),d(a,Math.min(1,s+.05),.47),d(a,o(s,.55,1),o(l,.42,.68)),d(a,.7*s,.62),j(e)]}function b(e,a="zip",s){let l,r=e<=5,t=Math.min(1,Math.max(0,e/100));if("mixto"===a){let a=s?function(e){let[a,s,l]=c(e);return[[0,d(a,.55*s,.14)],[20,d(a,.72*s,.29)],[50,d(a,o(s,.55,1),o(l,.42,.68))],[72,d(a,Math.min(1,s+.08),.45)],[86,d(a,Math.min(1,s+.04),.37)],[90,function(e){let[a,s]=c(e);return d(a,.82*s,.855)}(e)],[100,j(e)]]}(s):x;if(r)l=a[0][1];else{let s=Math.min(100,Math.max(0,e)),r=0;for(;r<a.length-2&&s>a[r+1][0];)r++;let[t,i]=a[r],[o,c]=a[r+1];l=n(i,c,Math.min(1,Math.max(0,(s-t)/(o-t))))}}else{let e,i=t*((e=s?"director"===a?[...v(s)].reverse():v(s):"director"===a?p:h).length-1),o=r?0:Math.min(e.length-2,Math.floor(i));l=n(e[o],e[o+1],r?0:i-o)}let i=e>=76?.7:e>=51?.5:e>=26?.35:e>=6?.2:.15;return s&&e>90&&(i=.7+.25*Math.min(1,(e-90)/10)),{color:l,glow:g(l,i),soft:g(l,.5*i)}}function N(e){return"aura"===e.auraFenix?{pal:t}:"rescoldo"===e.auraFenix?{pal:i}:"custom"===e.auraFenix?{pal:u(e.auraColor??"#FF8A1F")}:e.premium&&e.premiumFlame?{pal:u(e.premiumFlame)}:{}}function g(e,a){if(e.startsWith("#")){let s=e.slice(1),l=parseInt(s.slice(0,2),16),r=parseInt(s.slice(2,4),16),n=parseInt(s.slice(4,6),16);return`rgba(${l},${r},${n},${a})`}let s=e.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);return s?`rgba(${s[1]},${s[2]},${s[3]},${a})`:e}

  /* ── los objetos de color, la escala C y el dpr — verbatim ── */
let E=(e,a=1)=>{let s=parseInt(e.slice(1),16);return{r:s>>16&255,g:s>>8&255,b:255&s,a}},k=(e,a,s)=>e+(a-e)*s,L=(e,a,s)=>({r:k(e.r,a.r,s),g:k(e.g,a.g,s),b:k(e.b,a.b,s),a:k(e.a,a.a,s)}),S=(e,a=1)=>`rgba(${Math.round(e.r)},${Math.round(e.g)},${Math.round(e.b)},${Math.min(1,Math.max(0,e.a*a)).toFixed(3)})`;function R(e){let a=e.r/255,s=e.g/255,l=e.b/255,r=Math.max(a,s,l),n=Math.min(a,s,l),t=(r+n)/2;if(r===n)return[0,0,t];let i=r-n;return[60*(r===a?(s-l)/i+6*(s<l):r===s?(l-a)/i+2:(a-s)/i+4),t>.5?i/(2-r-n):i/(r+n),t]}function O(e,a,s,l){let r=(1-Math.abs(2*s-1))*a,n=(e%360+360)%360/60,t=r*(1-Math.abs(n%2-1)),[i,o,c]=n<1?[r,t,0]:n<2?[t,r,0]:n<3?[0,r,t]:n<4?[0,t,r]:n<5?[t,0,r]:[r,0,t],d=s-r/2,m=e=>255*Math.min(1,Math.max(0,e+d));return{r:m(i),g:m(o),b:m(c),a:l}}let C=[{core:E("#FFE9B0"),innerHot:E("#FF9A3D"),mid:E("#E0421B"),outer:E("#7A1604"),haze:E("#E0421B",64/255),halo:E("#E0421B",.4),glow:E("#E0421B",44/255),spark:E("#FFB050")},{core:E("#FFF4D6"),innerHot:E("#FFC24A"),mid:E("#FF6A1A"),outer:E("#8C1A06"),haze:E("#FF6A1A",85/255),halo:E("#FF6A1A",136/255),glow:E("#FF6A1A",64/255),spark:E("#FFC860")},{core:E("#FFFFFF"),innerHot:E("#FFE27A"),mid:E("#FF8A1F"),outer:E("#B21E0A"),haze:E("#FF8A1F",.4),halo:E("#FF8A1F",.6),glow:E("#FF8A1F",85/255),spark:E("#FFE080")},{core:E("#FFFFFF"),innerHot:E("#FFF1B0"),mid:E("#FFB53D"),outer:E("#E0421B"),haze:E("#FFB53D",119/255),halo:E("#FFB53D",170/255),glow:E("#FFB53D",.4),spark:E("#FFF0A0")},{core:E("#FFFFFF"),innerHot:E("#D6F0FF"),mid:E("#7AC8FF"),outer:E("#2E6BFF"),haze:E("#7AC8FF",119/255),halo:E("#7AC8FF",170/255),glow:E("#7AC8FF",.4),spark:E("#DCEEFF")}];function M(e){let a=e>>>0;return()=>{a|=0;let e=Math.imul((a=a+0x6d2b79f5|0)^a>>>15,1|a);return(((e=e+Math.imul(e^e>>>7,61|e)^e)^e>>>14)>>>0)/0x100000000}}function I(e){let a=window.devicePixelRatio||1,s=e.getBoundingClientRect().width;return Math.min(1.35,Math.max(1,a*(s>0?s/500:1)))}

  /* ── 2 · LA MONTURA — la ventana justa, el motor de siempre ── */
  function montar(host, o) {
    o = o || {};
    var l = Math.max(8, Math.round(o.width || 54));
    var r = Math.max(8, Math.round(o.height || 74));
    var n = (o.seed != null) ? o.seed : 7;
    var t = o.palette || null;
    var c = o.law || 'zip';
    var e0 = Math.min(1, Math.max(0, (o.evolution != null ? o.evolution : 0.5)));
    /* v14.21 · LA MEDIDA JUSTA: en miniatura (tight), el lienzo a dpr<=2
       y el latido a 36 — a 22 px la nitidez y el parpadeo son los
       mismos, y la hoja entera respira mejor */
    var qcap = Math.max(1, Math.min(3, o.q != null ? o.q : (o.mode === 'full' ? 3 : 2)));
    var fps = Math.max(24, Math.min(60, o.fps || (o.mode === 'full' ? 48 : 36)));

    var box = document.createElement('div');
    box.setAttribute('aria-hidden', 'true');
    box.setAttribute('data-nivel', String(e0));
    if (o.className) box.className = o.className;
    box.style.position = 'relative';

    var cv = document.createElement('canvas');
    cv.style.pointerEvents = 'none';

    var VP;
    if (o.mode === 'full') {
      /* el modo de la home: canvas 500 lógico, halo libre alrededor */
      var m = Math.ceil(0.95 * Math.max(l, r)) + 40;
      box.style.width = l + 'px'; box.style.height = r + 'px';
      cv.style.position = 'absolute';
      cv.style.left = '50%'; cv.style.bottom = (-m) + 'px';
      cv.style.transform = 'translateX(-50%)';
      cv.style.width = '500px'; cv.style.height = (500 + m) + 'px';
      VP = { W: 500, H: 500 + m, q: Math.min(qcap, window.devicePixelRatio || 1),
             ox: (500 - l) / 2, oy: 500 - r, ee: 1000 / Math.max(24, Math.min(60, o.fps || 60)), br: 1 };
    } else {
      /* LA VENTANA JUSTA: la llama a resolución real de dispositivo.
         br = el desenfoque del motor, a escala: sus constantes son
         absolutas para la llama de la home (r≈165); en miniatura se
         reducen en la misma proporción o la llama se vuelve papilla */
      var hp = Math.round(l * .20);   /* el halo, a los lados        */
      var tp = Math.round(r * .26);   /* las chispas, arriba         */
      var bp = Math.round(r * .12);   /* la brasa de la base, abajo  */
      var WW = l + hp * 2, WH = r + tp + bp;
      var br = Math.max(.18, Math.min(1, r / 165));
      box.style.width = WW + 'px'; box.style.height = WH + 'px';
      box.style.overflow = 'hidden';
      cv.style.position = 'absolute';
      cv.style.left = '0'; cv.style.top = '0';
      cv.style.width = WW + 'px'; cv.style.height = WH + 'px';
      VP = { W: WW, H: WH, q: Math.min(qcap, window.devicePixelRatio || 1),
             ox: hp, oy: tp, ee: 1000 / fps, br: br };
    }
    box.appendChild(cv);
    if (host) host.appendChild(box);
    else document.body.appendChild(box);

    function arranque(e) {
      var d = { current: cv }; // el mismo contrato del ref original
      var a;let s,i,o,m,h,p,x,f,j,v,b,N,g,A,y,k=d.current,w=VP.q;k.width=VP.W*w,k.height=VP.H*w;let T=k.getContext("2d");T.setTransform(w,0,0,w,0,0);let F=()=>{let e=Math.min(qcap,window.devicePixelRatio||1);.01>Math.abs(e-w)||(k.width=VP.W*(w=e),k.height=VP.H*w,T.setTransform(w,0,0,w,0,0),J())};window.addEventListener("resize",F);let P=e=>`blur(${(e*w*VP.br).toFixed(2)}px)`,D=Math.min(1,Math.max(0,e)),$=(m=Math.min(1,Math.max(0,(D-.05)/.8999999999999999)))*m*(3-2*m),z="director"===c?1-D:D,U=(a=t?(p=(h=t.glow.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/))?void 0!==h[4]?parseFloat(h[4]):1:.33,{core:E(t.core),innerHot:E(t.innerHot),mid:E(t.mid),outer:E(t.outer),haze:E(t.mid,Math.min(1,1.25*p)),halo:E(t.mid,Math.min(1,1.85*p)),glow:E(t.mid,p),spark:E(t.spark)}):(x=Math.min(.9999,Math.max(0,z))*(C.length-1),f=Math.min(C.length-2,Math.floor(x)),j=x-f,v=C[f],b=C[f+1],{core:L(v.core,b.core,j),innerHot:L(v.innerHot,b.innerHot,j),mid:L(v.mid,b.mid,j),outer:L(v.outer,b.outer,j),haze:L(v.haze,b.haze,j),halo:L(v.halo,b.halo,j),glow:L(v.glow,b.glow,j),spark:L(v.spark,b.spark,j)}),N=.35+.8*$,g=.65+.43*$,A=e=>{let[a,s,l]=R(e);return O(a,Math.min(1,s*N),Math.min(1,l*g),e.a)},y=e=>{let[a,s,l]=R(e);return O(a,Math.min(1,s*N),Math.min(1,l*g),e.a*(.5+.5*$))},{core:A(a.core),innerHot:A(a.innerHot),mid:A(a.mid),outer:A(a.outer),haze:y(a.haze),halo:y(a.halo),glow:y(a.glow),spark:A(a.spark)}),B=r*(.28+.44*$),q=B/1.6,V=l/2,G=.82*r,H=.6+.7*$,_=.7+.5*$,W=(e,a,s,l,r,n,t)=>{let i=Math.max(4,Math.round(.5*e)),o=document.createElement("canvas");o.width=i,o.height=i;let c=o.getContext("2d"),d=(a+1)/2*i,m=(s+1)/2*i,u=.5*i,h=c.createRadialGradient(d,m,0,d,m,u);for(let e=0;e<n.length;e++)h.addColorStop(n[e],S(l,r[e]));return c.filter=`blur(${(.5*t*VP.br).toFixed(2)}px)`,c.fillStyle=h,c.fillRect(0,0,i,i),c.filter="none",o},J=()=>{let e=2*Math.max(l,r),a=1.5*Math.max(l,r);s=W(2*e,0,0,U.glow,[U.glow.a,.5*U.glow.a,.2*U.glow.a,.07*U.glow.a,.02*U.glow.a,0],[0,.12,.24,.36,.45,.5],12),i=W(2*a,0,.4,U.haze,[U.haze.a,.5*U.haze.a,.2*U.haze.a,.07*U.haze.a,.02*U.haze.a,0],[0,.15,.3,.42,.48,.5],10),o=W(320,0,0,U.halo,[U.halo.a,.5*U.halo.a,.2*U.halo.a,.07*U.halo.a,.02*U.halo.a,0],[0,.15,.3,.42,.48,.5],8)};J();let Y=[],X=M(n),Z=M(7331),K=0,Q=performance.now(),ee=VP.ee,ea=0,es=!0,el=e=>{if(es)try{e-ea>=ee&&(ea=e,(e=>{let a=e*H;var n,t,c=1/60;for(let e of Y){if(e.life-=c/e.maxLife,e.life<=0)continue;e.y+=e.vy*c;let a=1+Math.min(2.5,Math.max(0,-e.vy/40));e.x+=e.vx*c*a,e.vy*=1-.18*c}for(let e=Y.length-1;e>=0;e--)Y[e].life<=0&&Y.splice(e,1);T.clearRect(0,0,VP.W,VP.H),T.save(),T.translate(VP.ox,VP.oy);{let e={x:V,y:G-.4*B},a=2*Math.max(l,r);T.drawImage(s,e.x-a,e.y-a,2*a,2*a)}{let e={x:V,y:G-.35*B},a=1.5*Math.max(l,r);T.drawImage(i,e.x-a,e.y-a,2*a,2*a)}let d=(e,s,l,r,n,t)=>{let i=q*s,o=B*l,c=e+n,d=G-o,m=[],u=[],h=1/0,p=1/0,x=-1/0,f=-1/0,j=(e,a)=>{e<h&&(h=e),e>x&&(x=e),a<p&&(p=a),a>f&&(f=a)};for(let s=0;s<12;s++){let l=s/11,n=1+.15*Math.sin(l*Math.PI),d=Math.pow(1-l,1.4)*n;l>.92&&(d*=(1-l)/.08);let h=.5*i*d,p=t*_*(.3+.7*l),x=a*Math.PI*2+r,f=(.5*Math.sin(x+6*l)+.28*Math.sin(2.1*x+13*l)+.14*Math.sin(4.3*x+27*l)+.07*Math.sin(8.7*x+53*l))*p,v=(.5*Math.sin(x+1.7+6*l)+.28*Math.sin(2.1*x+1.7+13*l)+.14*Math.sin(4.3*x+1.7+27*l)+.07*Math.sin(8.7*x+1.7+53*l))*p,b=(c-e)*l*l,N=e+b,g=Math.sin(a*Math.PI*2+3.1*l+r)*o*.015,A=G-l*o+g;m.push([N-h+f,A]),u.push([N+h+v,A]),j(N-h+f,A),j(N+h+v,A)}let v=new Path2D;v.moveTo(m[0][0],m[0][1]);for(let e=0;e<11;e++){let a=m[e],s=m[e+1],l=[(a[0]+s[0])/2,(a[1]+s[1])/2];v.quadraticCurveTo(a[0],a[1],l[0],l[1])}let b=Math.sin(a*Math.PI*2+r+1.4)*t*.5*_;v.quadraticCurveTo(m[11][0],m[11][1],c+b,d),j(c+b,d);for(let e=11;e>=1;e--){let a=u[e],s=u[e-1],l=[(a[0]+s[0])/2,(a[1]+s[1])/2];v.quadraticCurveTo(a[0],a[1],l[0],l[1])}let N=.7*(Math.abs(u[0][0]-m[0][0])/2);return v.bezierCurveTo(u[0][0],u[0][1]+N,m[0][0],m[0][1]+N,m[0][0],m[0][1]),j(m[0][0],m[0][1]+N),v.closePath(),{path:v,bounds:{minX:h,minY:p,maxX:x,maxY:f}}},m=.1+.9*$,h=.5+.5*$,p=d(V,.85,1,0,0,.1*q),x=d(V-.2*q*h,.55,.72,1.1,-(.2*q)*h,.08*q),f=d(V+.2*q*h,.55,.68,2.3,.22*q*h,.08*q),j=(e,a)=>{if(a<.02)return;let s=e.bounds,l={x:(s.minX+s.maxX)/2,y:(s.minY+s.maxY)/2},r=1.5*Math.max(s.maxX-s.minX,s.maxY-s.minY);T.save(),T.globalAlpha=a,T.drawImage(o,l.x-r,l.y-r,2*r,2*r),T.restore()};j(p,1),j(x,m),j(f,m);let v=(e,a,s,l,r)=>{if(r<.02)return;let n=e.bounds,t=T.createLinearGradient(0,n.maxY,0,n.minY);a.forEach((e,a)=>t.addColorStop(s[a],S(e))),T.save(),T.beginPath(),T.rect(n.minX-10,n.minY-10,n.maxX-n.minX+20,n.maxY-n.minY+20),T.clip(),T.globalAlpha=r,T.filter=P(l),T.fillStyle=t,T.fill(e.path),T.restore()},b=[0,.55,1];v(x,[U.mid,U.innerHot,{...U.outer,a:0}],b,3,m),v(f,[U.mid,U.innerHot,{...U.outer,a:0}],b,3,m),v(p,[U.outer,U.mid,U.innerHot,{...U.innerHot,a:0}],[0,.4,.8,1],2.5,1);{let e=d(V,.32,.62,.4,0,.04*q),a=e.bounds,s=(a.minX+a.maxX)/2,l=a.minY+.85*(a.maxY-a.minY),r=+Math.min(a.maxX-a.minX,a.maxY-a.minY),n=T.createRadialGradient(s,l,0,s,l,r);n.addColorStop(0,S(U.core)),n.addColorStop(.55,S(U.innerHot,.85)),n.addColorStop(1,S(U.innerHot,0)),T.save(),T.beginPath(),T.rect(a.minX-10,a.minY-10,a.maxX-a.minX+20,a.maxY-a.minY+20),T.clip(),T.filter=P(1.5),T.fillStyle=n,T.fill(e.path),T.restore()}{let e=.5*q,a=.08*B,s=G-.02*B,l=T.createRadialGradient(V,s,0,V,s,.5*Math.min(e,a));l.addColorStop(0,S(U.core)),l.addColorStop(.55,S(U.innerHot,.6)),l.addColorStop(1,S(U.innerHot,0)),T.save(),T.beginPath(),T.rect(V-e/2-10,s-a/2-10,e+20,a+20),T.clip(),T.filter=P(3),T.fillStyle=l,T.beginPath(),T.ellipse(V,s,e/2,a/2,0,0,2*Math.PI),T.fill(),T.restore()}if(Y.length<12&&Z()<1/60*(3+21*$)){let e,a,s,l,r,i=Z();i<.6?(e=.85,a=1,s=0):i<.8?(e=.55,a=.72,s=-(.2*q)*h):(e=.55,a=.68,s=.22*q*h);let o=.15+.8*Z(),c=.5>Z()?-1:1,d=V+s*o*o,m=1+.15*Math.sin(o*Math.PI),u=q*e*.5*(Math.pow(1-o,1.4)*m*(o>.92?(1-o)/.08:1)),p=G-o*B*a;n=d+c*u,t=(l=Math.min(1,Math.max(0,o)))<.25?L(U.core,U.innerHot,l/.25):l<.6?L(U.innerHot,U.mid,(l-.25)/.35):L(U.mid,U.outer,(l-.6)/.4),Y.length>=12&&(Y.sort((e,a)=>e.life-a.life),Y.shift()),(r={x:n,y:p,vx:0,vy:0,flickerPhase:0,r:1,life:1,maxLife:1,color:t}).vy=-(B*(.12+.14*X())),r.vx=(0===Math.sign(n)?.5>X()?-1:1:Math.sign(n))*q*(.015+.04*X()),r.flickerPhase=X()*Math.PI*2,r.r=q*(.008+.014*X()),r.life=1,r.maxLife=1.6+1.4*X(),Y.push(r)}let N=.45+.55*$,g=.7+.5*$;for(let a of Y){if(a.life<=0)continue;let s=(.55+.45*Math.sin(e*Math.PI*14+a.flickerPhase))*(a.life<.1?a.life/.1:a.life>.75?(1-a.life)/.25:1)*.9*N,l=a.r*g,r=T.createRadialGradient(a.x,a.y,0,a.x,a.y,2*l);r.addColorStop(0,S(a.color,s)),r.addColorStop(.4,S(a.color,.4*s)),r.addColorStop(1,S(a.color,0)),T.fillStyle=r,T.beginPath(),T.arc(a.x,a.y,2*l,0,2*Math.PI),T.fill()}T.restore()})((e-Q)/2500)),K=requestAnimationFrame(el)}catch{}};K=requestAnimationFrame(el);let er=()=>{document.hidden?(es=!1,K&&cancelAnimationFrame(K)):es||(es=!0,ea=0,K=requestAnimationFrame(el))};return document.addEventListener("visibilitychange",er),()=>{es=!1,K&&cancelAnimationFrame(K),document.removeEventListener("visibilitychange",er),window.removeEventListener("resize",F)}
    }

    var limpiar = arranque(e0);
    return {
      box: box,
      set: function (nivel) {
        try { if (limpiar) limpiar(); } catch (_) {}
        var n2 = Math.min(1, Math.max(0, nivel));
        box.setAttribute('data-nivel', String(n2));
        limpiar = arranque(n2);
      },
      stop: function () {
        try { if (limpiar) limpiar(); } catch (_) {}
        limpiar = null;
        try { box.remove(); } catch (_) {}
      }
    };
  }

  /* ── 3 · LA PUERTA — la casa, la carta y los pases la leen ─── */
  window.FUEGO_FLAMA = {
    v2: true,
    montar: montar,
    /* la paleta que usa la home para ESTE estado (aura, rescoldo,
       premium…) — null = la escala C de la casa (lo de siempre) */
    paletaDelEstado: function (st) {
      try { return N(st || {}).pal || null; } catch (_) { return null; }
    },
    leyDelEstado: function (st) {
      try { return (st && st.colorLaw) || 'zip'; } catch (_) { return 'zip'; }
    },
    /* el color del número de fuego, con la MISMA ley de la home:
       color, glow y soft — verbatim de b(intensity, colorLaw, aura) */
    colorNumero: function (nivel, ley, aura) {
      try {
        return b(nivel, ley || 'zip', aura || null);
      } catch (_) {
        return { color: '#FF8A1F', glow: 'rgba(255,138,31,0.35)', soft: 'rgba(255,138,31,0.175)' };
      }
    },
    version: 'v14.21.0'
  };
})();
