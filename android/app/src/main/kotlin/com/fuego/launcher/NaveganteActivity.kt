package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v14.2.0 «BRASAS EN CASA» — EL NAVEGANTE SE VISTE DE BRASAS
// ─────────────────────────────────────────────────────────────────────────────
// La búsqueda rápida ya no abre el navegador viejo: abre BRASAS (el
// navegador v14), servido por LA CASA en 127.0.0.1/brasas/ — DENTRO
// del APK, sin red externa, sin previews muertos, sin 404.
//
// Esta actividad es EL CASCO nativo:
//   · UNA WebView con BRASAS (index + ?q= / ?url= / ?engine= / ?private=).
//   · BrasasNative (addJavascriptInterface): openWeb / setDesktopMode /
//     openExternal — el puente oficial de la guía de BRASAS.
//   · LA CAPA REAL: la web que no se deja incrustar (o que BRASAS
//     manda «abrir web real») vive en una WebView nativa a pantalla
//     completa ENCIMA de BRASAS — con LA PUERTA y el escudo.
//   · LA PUERTA DE DOMINIOS: LA LEY INTACTA (pase vivo → libre ·
//     puerta off → libre · permitidos → libre · web enemiga →
//     «ESTO PIDE PASE» con la CONCESIÓN TRANQUILA · bloqueadas →
//     sin puerta). Los iframes enemigos se cortan en silencio y
//     BRASAS enseña su intersticial → «Abrir web real» → capa real.
//   · EL ESCUDO: los 80.000 dominios en shouldInterceptRequest.
//   · EL ATRÁS DE SIEMPRE: velos → capa real → __brasasBack()
//     (v14.5: en la raíz, ATRÁS vuelve a la casa — como en cualquier
//     app; nunca a mitad de la navegación).
//   · v14.2.2 «A RAS»: el casco vive a PANTALLA TOTAL (edge-to-edge,
//     sin bordes negros arriba ni abajo). Los insets del sistema se
//     inyectan a BRASAS como variables CSS (--sa-top/--sa-cam/--sa-
//     bottom): el omnibar y la toolbar respiran DEBAJO de la cámara
//     y del gesto, pero la web llena TODA la pantalla.
//   · CONTRATOS v10 INTACTOS: d0/e0 (NaveganteBridge), extras
//     fuego_query/fuego_url, la firma de MainActivity.
// ─────────────────────────────────────────────────────────────────────────────

import android.annotation.SuppressLint
import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
// v17.6.0 · RETIRO DEL ESPEJO NATIVO: ObjectAnimator/Canvas/Paint se
// fueron con él — la burbuja del temporizador es el CLON del SPA
// inyectado en la propia página (cero widgets nativos nuevos).
// ('import android.widget.LinearLayout' ya vivía en el grupo de abajo.)
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Message
import androidx.core.view.WindowCompat
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.DownloadListener
import android.webkit.GeolocationPermissions
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.ScrollView
import android.widget.TextView
import java.io.ByteArrayInputStream
import java.util.Locale

class NaveganteActivity : Activity() {

    companion object {
        /// v11/v14 · compatibilidad con el puente (NaveganteBridge consume
        /// esta lista por reflexión: los minutos pagados en el gate que
        /// la economía canónica aún no ha cobrado).
        @JvmField
        val d0 = ArrayList<Int>()

        /// La instancia viva — ¿está el Navegante en pantalla?
        @JvmField
        @Volatile
        var e0: NaveganteActivity? = null

        /// Las dosis de la casa — las de la carta y el peaje: 2/5/10/15 min.
        val DOSIS = intArrayOf(2, 5, 10, 15)
        val COSTES = intArrayOf(2, 5, 12, 20)

        /// La inyección de la huella: el lienzo susurra distinto cada vez.
        private const val FP_JS = """
        (function(){try{
          if(window.__fuegoFP)return;window.__fuegoFP=1;
          var n=(Math.random()-0.5)*2;
          var td=HTMLCanvasElement.prototype.toDataURL;
          HTMLCanvasElement.prototype.toDataURL=function(t){
            try{var c=document.createElement('canvas');c.width=1;c.height=1;
                var x=c.getContext('2d');x.fillStyle='rgba('+((128+n*64)|0)+','
                +((n*32)|0)+',0,.012)';x.fillRect(0,0,1,1);}catch(e){}
            return td.apply(this,arguments)};
          var gp=WebGLRenderingContext.prototype.getParameter;
          WebGLRenderingContext.prototype.getParameter=function(p){
            if(p==37445)return 'Fuego';if(p==37446)return 'La Casa';
            return gp.apply(this,arguments)};
        }catch(e){}})();
"""

        /// v16.1 · §8 · LA LLAMA DEL TEMPORIZADOR — el número (1-100) junto
        /// a la llama del sheet del temporizador de BRASAS es EL MISMO valor
        /// de Home (fuente única: BrasasNative.nivelFuego()).
        /// v17.5.0 · FASE N1 · EL ESPEJO DEL TEMPORIZADOR — un
        /// observador lee la ventana viva del temporizador de BRASAS
        /// (su aria-label cambia con cada tick) y se la cuenta al
        /// nativo por el puente: el tiempo puede viajar a las páginas
        /// visitadas (la brújula de arriba). Idempotente y defensivo.
        private const val TIMER_ESPEJO_JS = """
(function(){try{
  if(window.__fuegoTimerEspejo)return;window.__fuegoTimerEspejo=1;
  var hubo=false;
  setInterval(function(){
    try{
      var b=document.querySelector('button[aria-label^="Temporizador"]');
      if(b){
        var t=(b.getAttribute('aria-label')||'').trim();
        if(!t)return;
        var u=(b.className||'').indexOf('nv-timer-urgent')>=0;
        if(window.BrasasNative&&window.BrasasNative.timerEspejo)
          window.BrasasNative.timerEspejo(t,u?1:0);
        hubo=true;
      }else if(hubo){
        hubo=false;
        if(window.BrasasNative&&window.BrasasNative.timerEspejoFin)
          window.BrasasNative.timerEspejoFin();
      }
    }catch(e){}
  },500);
}catch(e){}})();
"""

        /// v17.6.0 · LA BURBUJA DEL SPA, CLONADA — se inyecta en las
        /// páginas visitadas: píldora IDÉNTICA a la del SPA de BRASAS
        /// (rounded-full, filete brasa, fondo #0B0B0B/92, blur, anillo
        /// de progreso y texto tabular de 13.5px; urgente = la
        /// animación de 2.4 s del filete), fija arriba y ARRASTRABLE
        /// con el dedo. El estado lo empuja el nativo con cada tick
        /// del espejo (window.__fuegoTimerSet). Sin segundo reloj.
        private const val BURBUJA_JS = """
(function(){try{
  if(window.__fuegoBurbuja)return;window.__fuegoBurbuja=1;
  var el=document.createElement('div');
  el.id='fuego-timer';el.setAttribute('role','timer');
  el.innerHTML='<svg width="20" height="20" viewBox="0 0 20 20" style="flex:none">'+
    '<circle cx="10" cy="10" r="7.5" fill="none" stroke="rgba(255,138,31,.18)" stroke-width="2"/>'+
    '<circle class="ft-prog" cx="10" cy="10" r="7.5" fill="none" stroke="#FFB53D" stroke-width="2" stroke-linecap="round" transform="rotate(-90 10 10)"/></svg><span></span>';
  var css=document.createElement('style');
  css.textContent=
    '#fuego-timer{position:fixed;left:50%;top:28px;z-index:2147483647;'+
    'height:36px;transform:translateX(-50%);display:none;align-items:center;'+
    'gap:10px;border-radius:999px;border:1px solid rgba(255,138,31,.3);'+
    'background:rgba(11,11,11,.92);padding:0 14px 0 12px;'+
    'box-shadow:0 6px 22px -6px rgba(255,138,31,.35);'+
    'font:500 13.5px/1 system-ui,sans-serif;letter-spacing:.06em;color:#FFB53D;'+
    'backdrop-filter:blur(12px);-webkit-backdrop-filter:blur(12px);'+
    'touch-action:none;user-select:none;-webkit-user-select:none;cursor:grab;'+
    'transition:opacity .25s ease;opacity:0}'+
    '#fuego-timer.ft-on{display:flex}'+
    '#fuego-timer.ft-nacida{opacity:1}'+
    '#fuego-timer span{font-variant-numeric:tabular-nums;white-space:nowrap}'+
    '#fuego-timer.ft-urgent{color:#FF8A1F;animation:ft-urgent 2.4s ease-in-out infinite}'+
    '#fuego-timer.ft-urgent .ft-prog{stroke:#E0421B}'+
    '@keyframes ft-urgent{0%,100%{border-color:rgba(255,138,31,.35);box-shadow:0 0 rgba(255,181,61,0)}50%{border-color:rgba(255,181,61,.6);box-shadow:0 0 16px 2px rgba(255,181,61,.3)}}';
  (document.head||document.documentElement).appendChild(css);
  (document.body||document.documentElement).appendChild(el);
  window.__fuegoTimerSet=function(label,urgent,pct){
    try{
      if(!label){el.classList.remove('ft-nacida');
        setTimeout(function(){if(!el.classList.contains('ft-nacida'))el.classList.remove('ft-on')},260);
        return}
      var m=/(\d{1,2}):(\d{2})(?::(\d{2}))?/.exec(String(label));
      el.lastChild.textContent=m?m[0]:String(label).slice(0,16);
      el.classList.add('ft-on');
      el.classList.toggle('ft-urgent',!!urgent);
      var ring=el.querySelector('.ft-prog');
      if(ring){var c=2*Math.PI*7.5;
        var p=Math.max(0,Math.min(1,Number(pct)||0));
        ring.setAttribute('stroke-dasharray',(c*p)+' '+c)}
      requestAnimationFrame(function(){el.classList.add('ft-nacida')});
    }catch(e){}
  };
  // ARRASTRABLE (como las burbujas de chat de los grandes): el dedo
  // la lleva y se queda donde la dejes (con clamp a la pantalla).
  var drag=null;
  el.addEventListener('touchstart',function(e){
    if(e.touches.length!==1)return;
    var t=e.touches[0];
    drag={x:t.clientX,y:t.clientY,l:el.offsetLeft,t:el.offsetTop};
    el.style.transition='none';
  },{passive:true});
  el.addEventListener('touchmove',function(e){
    if(!drag)return;
    var t=e.touches[0];
    var w=el.offsetWidth||140,h=el.offsetHeight||36;
    var x=Math.max(8,Math.min(window.innerWidth-w-8,drag.l+(t.clientX-drag.x)));
    var y=Math.max(8,Math.min(window.innerHeight-h-8,drag.t+(t.clientY-drag.y)));
    el.style.left=x+'px';el.style.top=y+'px';el.style.transform='none';
    e.preventDefault();
  },{passive:false});
  el.addEventListener('touchend',function(){drag=null;el.style.transition='';});
}catch(e){}})();
"""

        private const val LLAMA_JS = """
        (function(){try{
          if(window.__fuegoLlama)return;window.__fuegoLlama=1;
          function nivel(){
            try{return window.BrasasNative&&window.BrasasNative.nivelFuego?window.BrasasNative.nivelFuego():45}catch(e){return 45}
          }
          function color(v){return v>=80?'#FFD166':v>=50?'#FF8A1F':'#FFB53D'}
          function pintar(){
            var hojas=document.querySelectorAll('div[class*="rounded-t-[26px]"]');
            for(var i=0;i<hojas.length;i++){
              var sh=hojas[i];if(sh.__fuegoChip)continue;
              var svg=sh.querySelector&&sh.querySelector('svg');
              if(!svg)continue;
              var v=nivel(),c=color(v);
              var chip=document.createElement('div');
              chip.setAttribute('aria-label','Nivel de fuego '+v);
              chip.style.cssText='display:flex;align-items:center;gap:6px;'+
                'margin-left:10px;padding:3px 10px;border-radius:11px;'+
                'background:rgba(255,138,31,.10);border:1px solid rgba(255,138,31,.22);'+
                'color:'+c+';font:600 12px/1 ui-monospace,monospace;'+
                'letter-spacing:.04em';
              var fl=document.createElementNS('http://www.w3.org/2000/svg','svg');
              fl.setAttribute('viewBox','0 0 24 24');fl.setAttribute('width','13');fl.setAttribute('height','13');
              fl.innerHTML='<path d="M12 2c1 3 2.5 3.5 3.5 4.5A5 5 0 0 1 17 10a5 5 0 1 1-10 0c0-.3 0-.6.1-.9a2 2 0 1 0 3.3-2C8 4.5 11 2 12 2Z" fill="'+c+'"/>';
              var tx=document.createElement('span');tx.textContent=String(v);
              chip.appendChild(fl);chip.appendChild(tx);
              var fila=svg.parentElement;
              try{fila.appendChild(chip);sh.__fuegoChip=chip}catch(e){}
            }
          }
          pintar();
          try{new MutationObserver(pintar).observe(
            document.documentElement,{childList:true,subtree:true})}catch(e){}
        }catch(e){}})();
        """

        /// v14.2 «BRASAS EN CASA» · LOS GESTOS EN LA WEB DEL NAVEGANTE:
        /// (a) swipe-down cierra sheets · (b) menú contextual nativo ·
        /// (c) enlaces → pestaña nueva · (d) ajar ventanas emergentes ·
        /// (e) v15.12.0 · EL CHIP DE LECTURA VIVO (el del bundle murió).
        /// v17.7 · LA EXCLUSIÓN REAL DE VPN (mandato §9): BRASAS trae la
        /// fila «El Escudo de Red» en sus Ajustes (bundle sincronizado
        /// byte a byte — no se parchea el bundle). Esta ley mínima la
        /// OCULTA del DOM vivo: sin botón, sin ajuste, sin simulación.
        /// El MutationObserver cubre el montaje tardío de React.
        private const val ESCUDO_OFF_JS = """
        (function(){try{
          if(window.__fuegoEscudoOff)return;window.__fuegoEscudoOff=1;
          function ocultar(){
            try{
              var ns=document.querySelectorAll('button,div[role="button"],a,li,div');
              for(var i=0;i<ns.length;i++){
                var n=ns[i];
                if(n.dataset&&n.dataset.__fuegoOff)continue;
                if(n.childElementCount>3)continue;
                var t=(n.textContent||'').trim();
                if(t.indexOf('Escudo de Red')>=0&&t.length<40){
                  n.dataset.__fuegoOff='1';
                  n.style.display='none';
                }
              }
            }catch(e){}
          }
          ocultar();
          try{
            new MutationObserver(function(){ocultar()})
              .observe(document.documentElement,
                {childList:true,subtree:true});
          }catch(e){}
          setInterval(ocultar,2000);
        }catch(e){}})();
        """

        private const val GESTOS_JS = """
        (function(){try{
          if(window.__fuegoGestos)return;window.__fuegoGestos=1;

          // ── (a) v17.7 · SWIPE-DOWN, CON PERMISO (LA CURA DEL MENÚ) ──
          // v17.6.0 amplió el swipe-down a «todo lo que vela» y el
          // MENÚ del Navegante caía en la heurística: arrastrar su
          // contenido para hacer SCOLL lo cerraba (la denuncia del
          // Director: «al arrastrar hacia abajo, se cierra, se contrae
          // o vuelve hacia arriba»). v17.7 acota el gesto:
          //   1 · Los sheets con scroll propio del bundle (clase
          //     nv-scroll — el Menú entre ellos) quedan EXCLUIDOS: su
          //     contenido scrollea; cerrarlos es cosa de SU asa o de
          //     sus botones, no de un arrastre por el cuerpo.
          //   2 · El agarre exige la zona del ASA real (≤52px o 13%
          //     superior — el patrón del fuego-agarre de la casa) Y
          //     scrollTop===0: un scroll que nace arriba del contenido
          //     jamás se secuestra como cierre.
          //   3 · ftCerrar YA NO toca __brasasBack: cerrar una UI
          //     jamás navega el historial (el swipe sobre el Menú
          //     retrocedía la página por la puerta trasera).
          //   4 · Las puertas se prueban PROGRESIVAMENTE: si el
          //     backdrop ya cerró, no se dispara Escape a ciegas.
          function ftPareceSheet(n){
            try{
              var cn=' '+(n.className||'')+' ';
              // v17.7 · EXCLUSIÓN: sheet con scroll propio del bundle —
              // su cuerpo scrollea (el Menú); el swipe-down no es suyo.
              if(cn.indexOf('nv-scroll')>=0)return false;
              var cs=getComputedStyle(n);
              if(cs.display==='none'||cs.visibility==='hidden')return false;
              var w=parseFloat(cs.width);
              if(w<200)return false;
              var anclado=cs.position==='absolute'||cs.position==='fixed';
              var radio=parseFloat(cs.borderTopLeftRadius)||0;
              // seña clásica de la casa: anclado abajo + esquinas
              // superiores redondeadas (rounded-t de Tailwind).
              if(anclado&&radio>=12&&(cs.bottom==='0px'||parseFloat(cs.bottom)===0))return true;
              // sheets a pantalla casi completa (top:0 + alto).
              if(anclado&&radio>=12&&cs.top==='0px'&&
                 parseFloat(cs.height)>=window.innerHeight*0.35)return true;
              // seña universal de diálogo: role/aria-modal.
              if(n.getAttribute&&
                 (n.getAttribute('role')==='dialog'||n.getAttribute('aria-modal')==='true'))return true;
              // menús, drawers, velas y popovers con nombre de clase.
              if(anclado&&/(sheet|modal|drawer|vela|popover|dialog)/i.test(cn)&&
                 parseFloat(cs.height)<window.innerHeight*0.92)return true;
            }catch(e){}
            return false;
          }
          function ftBuscarSheet(el){
            var n=el,p=0;
            while(n&&n!==document.body&&p<9){
              if(ftPareceSheet(n))return n;
              n=n.parentElement;p++;
            }
            return null;
          }
          function ftPanelVivo(){
            var bd=document.querySelector(
              '.z-50.absolute.inset-0,[class*="backdrop"],[class*="overlay"]');
            return bd&&bd.getBoundingClientRect().height>0?bd:null;
          }
          function ftCerrar(){
            // v17.7 · puerta 1 (y única que ACTÚA): click en el
            // backdrop (cierra por diseño). NADA de __brasasBack: un
            // dismiss de UI JAMÁS navega el historial (la vieja puerta
            // 1 retrocedía la página al cerrar el Menú — efecto
            // colateral grave, sin perdón).
            var bd=ftPanelVivo();
            if(bd){try{bd.click()}catch(x){}}
            else{
              // v17.7 · sin backdrop: la tecla Escape — los modales de
              // React la escuchan de verdad. Ya no se disparan las tres
              // puertas a ciegas (podían cerrar sugerencias del
              // omnibar abiertas de rebote).
              try{document.dispatchEvent(new KeyboardEvent('keydown',
                {key:'Escape',code:'Escape',keyCode:27,which:27,bubbles:true,cancelable:true}))}catch(x){}
            }
          }
          var ST=null;
          document.addEventListener('touchstart',function(e){
            if(e.touches.length!==1)return;
            var t=e.touches[0];
            var el=document.elementFromPoint(t.clientX,t.clientY);
            if(!el)return;
            var sheet=ftBuscarSheet(el);
            if(!sheet)return;
            var r=sheet.getBoundingClientRect();
            // v17.7 · AGARRE HONESTO: sólo el ASA (≤52px o el 13%
            // superior — el patrón del fuego-agarre de la casa) Y con
            // el scroll del sheet ARRIBA (scrollTop===0). El cuerpo
            // que scrollea JAMÁS arma el cierre (era el secuestro).
            if(t.clientY-r.top>Math.max(52,r.height*0.13))return;
            try{if(sheet.scrollTop>0)return}catch(x){}
            ST={y:t.clientY,t:Date.now(),sheet:sheet,h:r.height};
          },{passive:true});
          document.addEventListener('touchmove',function(e){
            if(!ST)return;
            var t=e.touches[0],dy=t.clientY-ST.y;
            if(dy>0){ST.sheet.style.transition='none';
              ST.sheet.style.transform='translateY('+Math.min(dy,ST.h)+'px)';
              ST.sheet.style.opacity=String(Math.max(0.4,1-dy/(ST.h||1)))}
          },{passive:true});
          document.addEventListener('touchend',function(e){
            if(!ST)return;
            var dy=(e.changedTouches[0].clientY-ST.y);
            var ms=Math.max(1,Date.now()-ST.t);
            var vel=dy/ms;
            ST.sheet.style.transition='transform .18s ease,opacity .18s ease';
            ST.sheet.style.transform='';ST.sheet.style.opacity='';
            // cierre por distancia O por velocidad (el gesto vivo).
            if(dy>90||(dy>36&&vel>0.5))ftCerrar();
            ST=null;
          },{passive:true});

          // ── (b) LONG-PRESS EN ENLACES → MENÚ DE LA CASA ──────────────
          var LP=null,LPV=null;
          function menuEnlace(u,txt,px,py,imgUrl){
            var v=document.createElement('div');
            v.style.cssText='position:fixed;inset:0;z-index:9999;'+
              'background:rgba(0,0,0,.45);font-family:system-ui,sans-serif';
            /* v15.19 · S6 · EL MENÚ NACE JUNTO AL ENLACE (como Chrome),
               no en el centro: anclado al punto del long-press, con
               clamp a los límites de pantalla y cierre por toque fuera
               o arrastrando el velo hacia abajo. */
            v.dataset.__vy='0';
            function item(txt,fn,rojo){
              var b=document.createElement('button');
              b.textContent=txt;
              b.style.cssText='display:block;width:78vw;max-width:340px;'+
                'margin:6px auto;padding:14px 16px;font-size:14px;color:'+
                (rojo?'#e88':'#eee')+';background:#1c1a17;border:1px solid '+
                '#3a352e;border-radius:12px;text-align:center';
              b.onclick=function(){v.remove();if(fn)fn()};
              return b}
            var c=document.createElement('div');
            /* v15.19 · S6 · posicionamiento con clamp: cabe siempre */
            var vw=window.innerWidth,vh=window.innerHeight;
            var cw=Math.min(vw*0.86,380),ch=0;
            c.style.cssText='background:#141210;padding:14px 8px;'+
              'border-radius:16px;width:'+cw+'px;position:absolute;'+
              'box-shadow:0 18px 50px rgba(0,0,0,.6);transition:transform .18s ease';
            function clampMenu(){
              ch=c.offsetHeight||300;
              var x=(px!=null?px:vw/2)-cw/2;
              var y=(py!=null?py:vh/2)-30;
              x=Math.max(10,Math.min(vw-cw-10,x));
              y=Math.max(12,Math.min(vh-ch-12,y));
              c.style.left=x+'px';c.style.top=y+'px';
            }
            var t=document.createElement('div');
            t.textContent=(txt||u).substring(0,64);
            t.style.cssText='color:#8a8a8a;font-size:11px;padding:4px 12px'+
              ' 12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis';
            c.appendChild(t);
            // v15.9.4 · FIX 4b: ABRIR EN GRUPO — la pestaña nueva viaja
            // agrupada con la actual (tipo newTab + isPrivate heredado),
            // como Brave/Chrome. Y el click fantasma que seguía al
            // long-press (el navegador despacha click al soltar) muere
            // con un tap fantasma sobre el velo.
            // v15.16.0 · EL MENÚ SABE DÓNDE VIVE: en BRASAS (con
            // bridge) abre pestañas de la casa; en la capa real
            // (sin bridge) los enlaces van al navegador del sistema
            // y el ítem de capa real no aparece (ya estamos en ella).
            var nat=window.BrasasNative;
            if(nat&&nat.openWeb){
              c.appendChild(item('Abrir',function(){
                window.postMessage({type:'brasas',url:u},'*')}));
              /* v15.19 · AUD-3 · newTab de verdad: el bundle abre
                 PESTAÑA NUEVA (group: en el grupo de la activa o en
                 uno nuevo) — antes ambos ítems navegaban la activa. */
              c.appendChild(item('Abrir en pestaña nueva',function(){
                window.postMessage({type:'brasas',url:u,newTab:!0},'*')}));
              c.appendChild(item('Abrir en grupo',function(){
                window.postMessage({type:'brasas',url:u,newTab:!0,group:!0},'*')}));
              /* v15.19 · S6 · ventana nueva (multi-ventana/split) */
              if(nat.openInNewWindow){
                c.appendChild(item('Abrir en ventana nueva',function(){
                  try{if(!nat.openInNewWindow(u))window.postMessage({type:'brasas',url:u},'*')}catch(x){}}));
              }
              c.appendChild(item('Abrir en la capa real (con la Puerta)',
                function(){try{nat.openWeb(u)}catch(x){}}));
            }else{
              c.appendChild(item('Abrir',function(){
                try{location.href=u}catch(x){}}));
              c.appendChild(item('Abrir fuera (navegador del sistema)',function(){
                try{window.open(u,'_blank')}catch(x){}}));
            }
            if(imgUrl&&imgUrl!==u){
              c.appendChild(item('Abrir imagen',function(){
                window.postMessage({type:'brasas',url:imgUrl,newTab:!0},'*')}));
              c.appendChild(item('Copiar dirección de la imagen',function(){
                try{
                  if(nat&&nat.copyText){nat.copyText(imgUrl)}
                  else if(navigator.clipboard){navigator.clipboard.writeText(imgUrl)}
                }catch(x){}},false));
            }
            c.appendChild(item('Compartir',function(){
              try{nat&&nat.share?nat.share(u,txt||u):window.open(u)}catch(x){}}));
            /* v15.19 · S6 · copiar DE VERDAD (puente nativo al
               portapapeles; antes se compartia el link consigo mismo) */
            c.appendChild(item('Copiar dirección del enlace',function(){
              try{
                if(nat&&nat.copyText){nat.copyText(u)}
                else if(navigator.clipboard){navigator.clipboard.writeText(u)}
              }catch(x){}},false));
            c.appendChild(item('Cancelar',null));
            v.appendChild(c);
            v.onclick=function(){v.remove()};
            document.body.appendChild(v);
            clampMenu();
            /* v15.19 · S6 · cierre por gesto: arrastra el velo hacia
               abajo y el menú se va (con inercia visual mínima). */
            var vs=0,vd=null;
            v.addEventListener('touchstart',function(e){
              if(e.target!==v)return;vs=e.touches[0].clientY;vd=1;
            },{passive:true});
            v.addEventListener('touchmove',function(e){
              if(!vd)return;
              var dy=Math.max(0,e.touches[0].clientY-vs);
              c.style.transform='translateY('+Math.min(dy,220)+'px)';c.style.opacity=String(Math.max(0,1-dy/220));
            },{passive:true});
            v.addEventListener('touchend',function(e){
              if(!vd)return;vd=null;
              var dy=e.changedTouches[0].clientY-vs;
              if(dy>90){v.remove()}
              else{c.style.transform='';c.style.opacity='1'}
            },{passive:true});
          }
          document.addEventListener('touchstart',function(e){
            if(e.touches.length!==1)return;
            var el=e.target;
            /* v15.19 · S6 · el long-press también vive en imágenes
               (enlazadas o sueltas): se busca el <A> padre y, si la
               tocada ES una <img>, su src entra en el menú. */
            var img=el&&el.tagName==='IMG'?(el.currentSrc||el.src):null;
            while(el&&el!==document.body){
              if(el.tagName==='A'&&el.href){break}
              el=el.parentElement}
            if((!el||el===document.body||el.tagName!=='A')&&!img)return;
            var u=el&&el.tagName==='A'?el.href:img,
                txt=(el&&el.textContent||'').trim()||(img?'imagen':'');
            LP={x:e.touches[0].clientX,y:e.touches[0].clientY};
            LPV=setTimeout(function(){
              var px=LP&&LP.x,py=LP&&LP.y;LP=null;
              if(navigator.vibrate)try{navigator.vibrate(10)}catch(x){}
              menuEnlace(u,txt,px,py,img);
            },500);
          },{passive:true});
          // v15.9.4 · FIX 4: el cancelador lee el evento DEL MISMO
          // listener (el e_ global rezagado dejaba pasar el 1er move —
          // el menú saltaba aunque movieras el dedo).
          ['touchmove','touchend','touchcancel'].forEach(function(ev){
            document.addEventListener(ev,function(e){
              if(ev==='touchmove'&&LP&&e.touches&&e.touches[0]){
                var dx=Math.abs(e.touches[0].clientX-LP.x),
                    dy=Math.abs(e.touches[0].clientY-LP.y);
                if(dx>12||dy>12){clearTimeout(LPV);LP=null}
              }else{clearTimeout(LPV);LP=null}
            },{passive:true});
          });

          // ── (c) v15.19.3 · EL VELO NATIVO, RETIRADO ─────────────────
          // El velo de 8 s con su caja y su botón beige era un
          // SEGUNDO intersticial encima del que ya decide BRASAS
          // (WebView.tsx): su vigilante por intervalos perdía el load
          // de los iframes que ya habían cargado y pintaba su caja
          // sobre contenido vivo (vídeo 17:14, 37,9 s). Con
          // web-real-siempre (la app abre la capa real al instante)
          // no queda nada que velar aquí: la honestidad vive en el
          // bundle, la capa real vive en el nativo.

          // ── (e) v15.19 · S4 · EL CHIP DE LECTURA SE RETIRA —
          // la web real queda limpia (como Chrome); el modo lectura
          // vive en el MENÚ del navegador (openReader) y, sin puente
          // nativo, en el intersticial honesto. Nada flota sobre
          // la página del usuario.
        }catch(e){}})();
        """


        /// El UA de escritorio (la guía de BRASAS lo declara literal).
        private const val UA_ESCRITORIO =
            "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 " +
                "(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36"
    }

    val main = Handler(Looper.getMainLooper())
    lateinit var prefs: SharedPreferences
    lateinit var raiz: FrameLayout
    lateinit var brasas: WebView
    lateinit var barraProgreso: ProgressBar

    // LA CAPA REAL — la web que BRASAS manda afuera.
    var capaReal: FrameLayout? = null
    /// v17.5.0→v17.6.0 · EL ESTADO DEL TEMPORIZADOR — la etiqueta viva
    /// («Temporizador · quedan X») y su urgencia, tal como las lee el
    /// espejo del SPA. La burbuja que el usuario ve sobre las páginas
    /// es la del SPA CLONADA e inyectada en la propia página: no hay
    /// un segundo reloj nativo (orden del Director — fuera el espejo
    /// duplicado de la v17.5.0).
    var estadoTimer: Pair<String, Boolean>? = null
    /// El total (s) aprendido con la primera etiqueta vista — para el
    /// anillo de progreso de la burbuja.
    var timerTotalSeg = 0
    var webReal: WebView? = null
    var barraRealProgreso: ProgressBar? = null

    // Los velos de LA PUERTA.
    var veloPuerta: FrameLayout? = null
    var veloBloqueo: FrameLayout? = null
    var pendienteTrasPase: (() -> Unit)? = null

    // v16.2.1 · F4.1 §3 (defecto A-1 de la auditoría) — EL VIGÍA DEL
    // PASE WEB: la puerta sólo se consulta en EVENTOS de navegación;
    // una página restringida YA cargada en la capa real sobrevivía al
    // vencimiento del pase (nadie la re-juzgaba hasta el próximo clic
    // — el comentario de FuegoPip «contenido restringido jamás
    // sobrevive a su pase» era falso para la capa web). Este runnable
    // re-juzga cada segundo mientras la capa muestre un dominio
    // restringido: pase muerto y sin peaje de host → la capa se
    // cierra y LA CARTA vuelve a decidir.
    var vigiaPaseWeb: Runnable? = null
    // v16.2.2 · F4.2: ¿está el Navegante EN PANTALLA? MuroService.PFg
    // quedaba rancio en false (mostrarVeloPuerta lo pisa) y el vigía
    // callaba la carta con el usuario mirando. Verdad LOCAL.
    var naveEnPantalla = false

    // El estado del casco.
    var brasasUrl: String = ""
    var ultimoDominio: String = ""
    var escritorio = false
    var esperandoBack = false
    var bloqueos = 0
    var brasasCargada = false
    // v15.0.0 · el col del chrome de la capa real (para medir su
    // altura de verdad y vestir la web con la MEDIDA, no con un dp
    // adivinado).

    // El vídeo a pantalla completa (iframes de BRASAS).
    var videoView: View? = null
    var videoCallback: WebChromeClient.CustomViewCallback? = null
    var enDuelo = false

    // v14.2.2 «A RAS»: los insets del sistema, vivos, para:
    //   · inyectarlos a BRASAS como variables CSS (omnibar/toolbar
    //     nacen bajo la cámara y sobre el gesto, SIN bordes negros),
    //   · vestir la capa real y los velos (chrome nativo bajo cámara).
    /** v15.19.3+ · §3C · el velo de la rosa del handoff (si vive). */
    lateinit var rosaHandoff: android.widget.FrameLayout

    var insetsTop = 0
    var insetsBottom = 0
    // El límite REAL de la cámara (displayCutout) — puede ser MENOR
    // que la barra de estado: la brújula del temporizador sube hasta
    // aquí, alto de verdad, sin que la cámara se la coma.
    var insetsCam = 0
    // v15.0.0 · EL RECORTE EN HORIZONTAL — safeInsetLeft/Right: sin
    // ellos, girar el móvil pone el contenido bajo la cámara en el
    // costado (la denuncia «dimensiones no coherentes» en landscape).
    var insetsLeft = 0
    var insetsRight = 0

    // ─────────────────────────────────────────────────────────────────
    // EL NACIMIENTO
    // ─────────────────────────────────────────────────────────────────
    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        e0 = this
        // La carta guarda silencio mientras el Navegante vive — la
        // puerta de dominios está AQUÍ (v14.58 · P3: el silencio fino
        // es P && PFg — ver MuroService).
        try { MuroService.P = true } catch (_: Exception) {}
        prefs = NavegantePrefs.prefs(this)
        escritorio = prefs.getString("escritorio", "0") == "1"

        // v16.2.1 · F4.1 §3 (defecto A-3): ESTA actividad puede revivir
        // sola (Recientes / enlace VIEW del sistema / ventana nueva)
        // sin pasar por MainActivity ni por el Muro — y vivía con
        // FireState VACÍO: un pase web:dominio PAGADO y vivo en disco
        // era invisible (la puerta volvía a cobrar la carta) y el
        // bolsillo renacía en 3 (sobreventa de pases gratis). El
        // attach restaura la verdad del disco antes de abrir nada.
        try { FireState.attach(this) } catch (_: Exception) {}

        // ── v15.0.0 · EDGE-TO-EDGE DE VERDAD ──────────────────────
        // LA CAUSA RAÍZ de «no ocupa toda la pantalla / dimensiones
        // incoherentes»: Android 15 FUERZA edge-to-edge, pero en
        // Android ≤14 el decor seguía ajustándose a las barras → la
        // ventana NO llenaba el móvil (bandas muertas #0B0B0D arriba
        // y abajo) Y el listener leía insets a CERO (--sa-top:0px:
        // el omnibar bajo la cámara). Una línea — la misma ventana
        // en TODAS las versiones: la WebView llena la pantalla y el
        // pipeline de insets existente recibe los valores REALES.
        try {
            WindowCompat.setDecorFitsSystemWindows(window, false)
        } catch (_: Exception) {}
        // v15.0.0 · LA BARRA SE VISTE DE LA CASA — en Android ≤14 las
        // barras del sistema pueden mostrar el fondo de la ventana:
        // el MISMO negro del navegador, sin costura.
        try {
            window.statusBarColor = NavUi.cBg
            window.navigationBarColor = NavUi.cBg
        } catch (_: Exception) {}

        // v15.0.0 · EL ESCUDO, PRECALENTADO — la primera petición
        // web pagaba la carga de 90.000 dominios EN SU HILO (el
        // shouldInterceptRequest: 200-500 ms de parón en el primer
        // clic). Aquí nace en segundo plano: cuando el usuario
        // navegue, el escudo YA está armado.
        try {
            Thread({ try { Escudo.precalentar(this) } catch (_: Exception) {} }).start()
        } catch (_: Exception) {}

        raiz = FrameLayout(this).apply { setBackgroundColor(NavUi.cBg) }
        setContentView(raiz)

        // ── v14.2.2 «A RAS» ───────────────────────────────────────
        // El navegador ocupa TODA la pantalla: cero paddings en la
        // raíz (los bordes negros de la v14.2.1 murieron). Los insets
        // se capturan y viajan a BRASAS como variables CSS — el shell
        // decide dónde respira cada cosa (omnibar bajo la cámara,
        // toolbar sobre el gesto, la brújula pegada al límite real
        // de la cámara). env(safe-area-inset-*) sigue disponible en
        // la web como respaldo (viewport-fit=cover).
        try {
            raiz.setOnApplyWindowInsetsListener { _, insets ->
                // systemWindowInset* (camino clásico, API 20+,
                // deprecado en 29 pero VIVO y exacto).
                @Suppress("DEPRECATION")
                val top = insets.systemWindowInsetTop
                @Suppress("DEPRECATION")
                val bottom = insets.systemWindowInsetBottom
                insetsTop = top
                insetsBottom = bottom
                // El límite de la cámara: displayCutout (API 28+). Si
                // no hay recorte declarado, manda la barra de estado.
                var cam = 0
                var izq = 0
                var der = 0
                if (android.os.Build.VERSION.SDK_INT >= 28) {
                    try {
                        cam = insets.displayCutout?.safeInsetTop ?: 0
                        izq = insets.displayCutout?.safeInsetLeft ?: 0
                        der = insets.displayCutout?.safeInsetRight ?: 0
                    } catch (_: Exception) { cam = 0 }
                }
                insetsCam = if (cam > 0) cam else top
                insetsLeft = izq
                insetsRight = der
                // El pelo de progreso nace BAJO la cámara (pegado al
                // omnibar, no perdido tras el punch-hole).
                try {
                    val lp = barraProgreso.layoutParams as? FrameLayout.LayoutParams
                    if (lp != null) { lp.topMargin = top; barraProgreso.layoutParams = lp }
                } catch (_: Exception) {}
                // La capa real (si ya viste) se re-viste con los insets.
                try { vestirCapaRealConInsets() } catch (_: Exception) {}
                // Y las variables CSS viajan a BRASAS (idempotente).
                empujarInsetsBrasas()
                insets
            }
        } catch (_: Exception) {
            // Sin insets (rarísimo): la casa sigue en pie, a ras.
        }

        // EL PELO DE PROGRESO — ember, 2dp, arriba del todo.
        barraProgreso = ProgressBar(this, null, android.R.attr.progressBarStyleHorizontal).apply {
            max = 100
            progress = 0
            progressTintList = ColorStateList.valueOf(NavUi.cEmber)
            progressBackgroundTintList = ColorStateList.valueOf(Color.TRANSPARENT)
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(2), Gravity.TOP)
        }
        raiz.addView(barraProgreso)

        // BRASAS — la casa entera en una WebView.
        brasas = WebView(this).apply {
            setBackgroundColor(NavUi.cBg)
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.javaScriptCanOpenWindowsAutomatically = true
            settings.setSupportMultipleWindows(true)
            settings.mediaPlaybackRequiresUserGesture = true
            settings.loadWithOverviewMode = true
            settings.useWideViewPort = true
            // v16.1.2 (adversarial H7): BRASAS no carga file:// ni
            // content:// (la casa vive en el servidor local http) —
            // se apagan por código, no por omisión del framework.
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.textZoom = NavegantePrefs.zoom(prefs)
            settings.userAgentString = settings.userAgentString.replace("; wv)", ")")
            if (escritorio) settings.userAgentString = UA_ESCRITORIO
        }
        raiz.addView(brasas, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        // v15.0.0 · EL PELO, ENCIMA DE BRASAS — nació ANTES que la
        // WebView opaca y quedaba TAPADO para siempre: cero feedback
        // de progreso en cada carga (la causa silenciosa del «más
        // lenta y tosca»). Ahora respira sobre la web, bajo los velos.
        try { raiz.bringChildToFront(barraProgreso) } catch (_: Exception) {}

        vestirBrasas(brasas)
        brasas.addJavascriptInterface(BrasasNative(), "BrasasNative")

        // Las cookies de la casa.
        // v16.2.1 · F4.1 §9: cookies de TERCEROS APAGADAS en ambas
        // capas (la identidad del Navegante es anti-rastreo, estilo
        // Brave; antes venían ON de fábrica). Las de primer plano
        // (los inicios de sesión del usuario) siguen vivas.
        try {
            val cm = CookieManager.getInstance()
            cm.setAcceptCookie(true)
            cm.setAcceptThirdPartyCookies(brasas, false)
        } catch (_: Exception) {}

        // v16.2.1 · F4.1 §6 — PRECALENTADO SEGURO DE LA CAPA REAL.
        // Se CONSTRUYE la WebView (ajustes, clients, sin adjuntar al
        // árbol y SIN cargar nada) 1,2 s después del arranque, cuando
        // el primer paint ya pasó: el primer openWeb ahorra el costo
        // de creación (~decenas de ms en frío). Verificable
        // estáticamente como SEGURO: no navega (nada se carga, la
        // puerta no se consulta ni se esquiva), no toca cookies de
        // sesión, no reserva contenido restringido — y el ciclo de
        // vida ya la cubría (onResume/onPause/onDestroy con
        // null-safety desde siempre). MEJORA NO MEDIDA: la ganancia
        // real de velocidad queda pendiente de medir en Android.
        main.postDelayed({
            try {
                if (capaReal == null && !isDestroyed && !isFinishing) {
                    // Mismo patrón que abrirCapaReal: la capa nace
                    // CONSTRUCTA pero SIN adjuntar (parent == null) —
                    // la primera apertura la viste en el árbol.
                    construirCapaReal().also { capaReal = it }
                }
            } catch (_: Exception) {}
        }, 1200)

        // ¿Qué pide el launcher? búsqueda, URL directa, motor de siempre.
        // v12 · NAVEGADOR DEL SISTEMA: los enlaces del móvil llegan en
        // intent.data — la puerta y el escudo los esperan igual.
        val query = intent?.getStringExtra("fuego_query")
        val url = intent?.getStringExtra("fuego_url")
            // v16.2.2 · F4.2: http sin distinguir mayúsculas (defensa
            // en profundidad — misma ley que laPuertaDejaPasar).
            ?: intent?.dataString?.takeIf { it.startsWith("http", ignoreCase = true) }
        abrirBrasas(query, url)
    }

    /** v12 · singleTask: el Navegante YA está abierto y llega destino
        nuevo (búsqueda rápida o enlace del sistema) — BRASAS lo abre
        como pestaña nueva SIN recargar la casa (postMessage en caliente). */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val query = intent.getStringExtra("fuego_query")
        val url = intent.getStringExtra("fuego_url")
            ?: intent.dataString?.takeIf { it.startsWith("http", ignoreCase = true) }
        if (query != null || url != null) abrirBrasas(query, url)
    }

    override fun onDestroy() {
        detenerVigiaPaseWeb() // v16.2.1 · §3: el vigía no sobrevive a la casa
        try { brasas.destroy() } catch (_: Exception) {}
        try { webReal?.destroy() } catch (_: Exception) {}
        if (e0 === this) e0 = null
        // v14.58 · P3 (porte al casco BRASAS): la tarea del Navegante
        // muere — el Muro vuelve a proteger sin silencio de lejos.
        try { MuroService.P = false } catch (_: Exception) {}
        try { MuroService.PFg = false } catch (_: Exception) {}
        super.onDestroy()
    }

    override fun onResume() {
        super.onResume()
        e0 = this
        // v14.58 · P3 (porte al casco BRASAS): el usuario está DENTRO
        // del Navegante — su puerta de pases manda (la carta calla
        // para no duplicar fricción; el contrato original de P).
        try { MuroService.PFg = true } catch (_: Exception) {}
        naveEnPantalla = true // v16.2.2 · F4.2: verdad local del vigía
        // v15.18 · D4 · ...y la web despierta con él.
        try { brasas.onResume() } catch (_: Exception) {}
        try { webReal?.onResume() } catch (_: Exception) {}
        // v14.2 · el Navegante vuelve a pantalla: las colas nativas se
        // drenan solas por la casa (Dart) — aquí solo respiramos.
    }

    override fun onPause() {
        super.onPause()
        // v14.58 · P3 (porte al casco BRASAS): salió del Navegante (la
        // tarea vive de fondo): si abre una enemiga por RECIENTES o
        // cambio de app, el Muro protege OTRA VEZ — la carta ya no se
        // silencia de lejos.
        try { MuroService.PFg = false } catch (_: Exception) {}
        naveEnPantalla = false // v16.2.2 · F4.2: verdad local del vigía
        // v15.18 · D4 · la web duerme con la casa (timers pausados).
        try { brasas.onPause() } catch (_: Exception) {}
        try { webReal?.onPause() } catch (_: Exception) {}
        // v16.2.1 · F4.1 §9: las cookies se PERSISTEN al pausar — el
        // CookieManager retiene en RAM y un kill del proceso perdía
        // las sesiones recientes (nunca se llamaba a flush()).
        try { CookieManager.getInstance().flush() } catch (_: Exception) {}
    }

    // ─────────────────────────────────────────────────────────────────
    // ABRIR BRASAS — la URL viva de la casa + los parámetros del launcher.
    // ─────────────────────────────────────────────────────────────────
    // El destino que pidió el launcher (para reconstruir la URL si la
    // casa tarda en despertar).
    var pendienteQuery: String? = null
    var pendienteUrl: String? = null

    fun abrirBrasas(query: String?, url: String?) {
        pendienteQuery = query
        pendienteUrl = url
        // EN CALIENTE: BRASAS ya respira → pestaña nueva por su puente,
        // sin recargar la casa (tabs, grupos y estado intactos).
        if (brasasCargada && (query != null || url != null)) {
            enviarABrasas(query, url)
            return
        }
        val casa = CasaViva.url.ifBlank { "http://127.0.0.1:0/" }
        val base = casa.trimEnd('/') + "/brasas/"
        val motor = NavegantePrefs.motor(prefs)
        val sb = StringBuilder(base)
        val p = ArrayList<String>()
        if (!query.isNullOrBlank()) p.add("q=" + Uri.encode(query))
        if (!url.isNullOrBlank()) p.add("url=" + Uri.encode(url))
        p.add("engine=" + Uri.encode(motor.id))
        if (p.isNotEmpty()) sb.append('?').append(p.joinToString("&"))
        brasasUrl = sb.toString()

        // La casa puede tardar un latido en arrancar (puerto efímero).
        // Si no responde, reintentamos — nunca un 404 mudo.
        cargarBrasasConPaciencia(0)
    }

    /** El puente en caliente: {type:'brasas', query|url} — BRASAS abre
        pestaña nueva con su propia casa (la guía de integración §1.2). */
    fun enviarABrasas(query: String?, url: String?) {
        // v15.19.3+ · §3C · LA ROSA DEL HANDOFF — al llegar CON
        // búsqueda (fuego_query), la brújula original de v15.7.0
        // (la aguja virando al ESTE en 0,64 s) vela el arranque de
        // BRASAS y se retira sola. Sin búsqueda: directo (§E).
        // v16 · r21 (§9.3): entrada DIRECTA — sin rosa/velo/intersticial de
        // apertura. La brújula de BÚSQUEDA (§5, mostrarRosaHandoff) se
        // conserva: solo se invoca desde el flujo de búsqueda, no en la
        // entrada sin query.
        // v16.2.0 · §6: la rosa acompaña TAMBIÉN la entrada por URL
        // (fuego_url sin búsqueda) — la brújula original de v15.7 vela
        // todo handoff hacia BRASAS, en paralelo (no retrasa la carga).
        if (!query.isNullOrBlank() || !url.isNullOrBlank()) mostrarRosaHandoff()
        val sb = StringBuilder("window.postMessage({type:'brasas'")
        if (!query.isNullOrBlank()) sb.append(",query:").append(jsonDe(query))
        if (!url.isNullOrBlank()) sb.append(",url:").append(jsonDe(url))
        sb.append("},'*')")
        try {
            brasas.evaluateJavascript(sb.toString(), null)
        } catch (_: Exception) {
            // puente frío → recarga con los parámetros (plan B honesto:
            // cargarBrasasConPaciencia reconstruye con los pendientes).
            brasasCargada = false
            cargarBrasasConPaciencia(0)
        }
    }

    /** v14.2.2 «A RAS» · Los insets, como variables CSS en BRASAS:
        --sa-top (barra de estado) · --sa-cam (límite REAL de la
        cámara) · --sa-bottom (gesto inferior). El omnibar y la
        toolbar respiran con ellos; la brújula del temporizador
        sube hasta la cámara. Idempotente y defensivo (la WebView
        puede no existir aún o ya estar destruida). */
    fun empujarInsetsBrasas() {
        if (!::brasas.isInitialized) return
        // v15.9 · LA PRIMERA VERDAD DE LOS INSETS — si el listener aún
        // no ha entregado nada (Android 15 a veces lo retrasa al primer
        // layout), BRASAS nace con un fondo de armario: la barra de
        // estado y el gesto típicos (24dp). El listener real corrige al
        /// milisegundo con la medida exacta — pero el shell JAMÁS pinta
        // una barra a sangre de cámara (la cura de los 258/303px muertos).
        try {
            if (insetsTop <= 0 || insetsBottom <= 0) {
                val barra = dp(24).toInt()
                if (insetsTop <= 0) insetsTop = barra
                if (insetsBottom <= 0) insetsBottom = barra
                if (insetsCam <= 0) insetsCam = barra
            }
        } catch (_: Exception) {}
        try {
            // v15.0.0 · SUCIO, NO ENVIADO — con el teclado abierto
            // (adjustResize) el listener disparaba una evaluación JS
            // + relayout de la casa POR FRAME de la animación. Ahora
            // sólo cruzan los cambios REALES.
            val huella = "$insetsTop|$insetsCam|$insetsBottom|$insetsLeft|$insetsRight"
            if (huella == _insetsHuella) return
            _insetsHuella = huella
            val dCss = try { resources.displayMetrics.density } catch (_: Exception) { 1f }
            fun cssPx(v: Int): Int = if (dCss > 0f) Math.round(v / dCss) else v
            val js = "(function(){try{" +
                "var r=document.documentElement.style;" +
                "r.setProperty('--sa-top','" + cssPx(insetsTop) + "px');" +
                "r.setProperty('--sa-cam','" + cssPx(insetsCam) + "px');" +
                "r.setProperty('--sa-bottom','" + cssPx(insetsBottom) + "px');" +
                "r.setProperty('--sa-left','" + cssPx(insetsLeft) + "px');" +
                "r.setProperty('--sa-right','" + cssPx(insetsRight) + "px');" +
                "}catch(e){}})();" +
                // v15.9 · LA ELASTICIDAD INYECTADA — el switcher y la
                // home reparten el alto REAL (flex) y las barras pegan
                // a los insets: muertos los 258/303px de las capturas.
                "(function(){try{" +
                "var sw=document.querySelector('[data-nv-content]');" +
                "var root=document.querySelector('.relative.flex.h-full.min-h-0.flex-1');" +
                "if(root&&!root.hasAttribute('data-nv-root'))root.setAttribute('data-nv-root','1');" +
                // El switcher: su contenedor de scroll ya es flex-1; el
                // grid interno crece con el espacio disponible.
                "var gr=document.querySelector('.nv-scroll.flex-1.overflow-y-auto');" +
                "if(gr){gr.style.minHeight='0';}" +
                // La home del Navegante (newtab): su columna reparte.
                "var nt=document.querySelector('.relative.flex.min-h-full.flex-col');" +
                "if(nt){nt.classList.add('nv-newtab-col');" +
                // v15.9.1 · SIN BORDES EXCESIVOS — el componente trae" +
                // pt-6/pb-10 FIJOS que se SUMABAN a los insets (24+40px de" +
                // aire muerto bajo la cámara y sobre el gesto). La columna" +
                // reparte con space-evenly; los paddings verticales fijos" +
                // mueren y SOLO los insets del sistema respiran." +
                "nt.style.paddingTop='var(--sa-top)';nt.style.paddingBottom='var(--sa-bottom)';}" +
                "}catch(e){}})()"
            brasas.evaluateJavascript(js, null)
        } catch (_: Exception) {}
    }

    /// v15.0.0 · la huella del último envío de insets (sucio-check).
    private var _insetsHuella = ""

    fun cargarBrasasConPaciencia(intento: Int) {
        // v15.18 · D3 · la actividad puede morir a mitad del ciclo.
        if (isDestroyed || isFinishing) return
        val casa = CasaViva.url
        if (casa.isBlank() && intento < 20) {
            main.postDelayed({
                if (!isDestroyed && !isFinishing) cargarBrasasConPaciencia(intento + 1)
            }, 250)
            return
        }
        // La URL se reconstruye AHORA: si la casa despertó entre
        // intentos, el puerto efímero ya es el vivo (nunca un :0 muerto).
        val base = casa.trimEnd('/') + "/brasas/"
        val motor = NavegantePrefs.motor(prefs)
        val p = ArrayList<String>()
        if (!pendienteQuery.isNullOrBlank()) p.add("q=" + Uri.encode(pendienteQuery))
        if (!pendienteUrl.isNullOrBlank()) p.add("url=" + Uri.encode(pendienteUrl))
        p.add("engine=" + Uri.encode(motor.id))
        brasasUrl = base + (if (p.isEmpty()) "" else "?" + p.joinToString("&"))
        // v16.2.1 · F4.1 §6: la rosa también en la entrada por URL EN
        // FRÍO — v16.2.0 la mostraba aquí sólo con búsqueda (la promesa
        // del comentario de enviarABrasas «la rosa acompaña la entrada
        // por URL» era cierta sólo en caliente). Ahora el handoff por
        // URL (enlace del sistema / ventana nueva) recibe la misma
        // brújula animada de v15.7, PARALELA a la carga (no la retrasa).
        if (!pendienteQuery.isNullOrBlank() || !pendienteUrl.isNullOrBlank()) {
            mostrarRosaHandoff()
        }
        brasas.loadUrl(brasasUrl)
    }

    // ─────────────────────────────────────────────────────────────────
    // BRASAS — la WebView y sus leyes
    // ─────────────────────────────────────────────────────────────────
    @SuppressLint("SetJavaScriptEnabled", "ClickableViewAccessibility")
    fun vestirBrasas(wv: WebView) {
        wv.webViewClient = object : WebViewClient() {

            override fun shouldOverrideUrlLoading(
                view: WebView, request: WebResourceRequest
            ): Boolean {
                val u = request.url.toString()
                // EL REINTENTO del duelo: la URL viva, reconstruida ahora.
                if (u.startsWith("fuego://reintentar")) {
                    brasasCargada = false
                    enDuelo = false
                    cargarBrasasConPaciencia(0)
                    return true
                }
                val host = request.url.host ?: ""
                // La casa propia respira libre.
                if (host == "127.0.0.1" || host == "localhost") return false
                // Toda salida de BRASAS va a LA CAPA REAL — con la puerta.
                abrirCapaReal(u)
                return true
            }

            // v16.1.2 · LA CASA RENACE (adversarial H6): si muere el
            // renderer de BRASAS, la pantalla quedaba muerta para
            // siempre (sólo la capa real tenía cura — patrón 1430+).
            // Se destruye la WebView muerta y la casa se RECARGA: el
            // usuario pierde la pestaña, no el navegador.
            override fun onRenderProcessGone(
                view: WebView, detail: android.webkit.RenderProcessGoneDetail
            ): Boolean {
                try { (view.parent as? ViewGroup)?.removeView(view) } catch (_: Exception) {}
                try { view.destroy() } catch (_: Exception) {}
                brasas = WebView(this@NaveganteActivity).apply {
                    setBackgroundColor(NavUi.cBg)
                    settings.javaScriptEnabled = true
                    settings.domStorageEnabled = true
                    settings.javaScriptCanOpenWindowsAutomatically = true
                    settings.setSupportMultipleWindows(true)
                    settings.mediaPlaybackRequiresUserGesture = true
                    settings.loadWithOverviewMode = true
                    settings.useWideViewPort = true
                    settings.textZoom = NavegantePrefs.zoom(prefs)
                    settings.userAgentString =
                        settings.userAgentString.replace("; wv)", ")")
                    if (escritorio) settings.userAgentString = UA_ESCRITORIO
                    // v16.1.2 (adversarial H7): la casa nueva nace ya
                    // sin file:// ni content://.
                    settings.allowFileAccess = false
                    settings.allowContentAccess = false
                }
                // v16.1.2 (revisión E8): la casa renace ABAJO de todo
                // (índice 0) — los velos vivos y la capa real deben
                // seguir ENCIMA; sólo la barra de progreso se trae al
                // frente para seguir midiendo las cargas.
                raiz.addView(brasas, 0, FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
                try { raiz.bringChildToFront(barraProgreso) } catch (_: Exception) {}
                vestirBrasas(brasas)
                brasas.addJavascriptInterface(BrasasNative(), "BrasasNative")
                try {
                    val cm = CookieManager.getInstance()
                    cm.setAcceptCookie(true)
                    // v16.2.2 · F4.2 (P1-1): tras la muerte del renderer las
                    // cookies 3P volvían a ON — contradecía el endurecimiento
                    // de F4.1 en ambas capas.
                    cm.setAcceptThirdPartyCookies(brasas, false)
                } catch (_: Exception) {}
                brasasCargada = false
                cargarBrasasConPaciencia(0)
                return true
            }

            override fun shouldInterceptRequest(
                view: WebView, request: WebResourceRequest
            ): WebResourceResponse? {
                val host = request.url.host ?: ""
                if (host.isEmpty() || host == "127.0.0.1" || host == "localhost")
                    return null
                // EL ESCUDO — los 80.000.
                if (Escudo.bloquea(this@NaveganteActivity, prefs, host)) {
                    bloqueos++
                    NavegantePrefs.sumarEscudo(prefs, 1)
                    return respuestaVacia()
                }
                // LA PUERTA en silencio (iframes): la web enemiga sin pase
                // no respira NI embebida — BRASAS enseña su intersticial
                // y el usuario decide («Abrir web real» → capa real → velo).
                if (!laPuertaDejaPasar("https://$host/", silencioso = true)) {
                    return respuestaVacia()
                }
                return null
            }

            override fun onPageStarted(view: WebView, url: String, favicon: android.graphics.Bitmap?) {
                barraProgreso.visibility = View.VISIBLE
                // v15.9 · LOS INSETS, AL PRINCIPIO DE CADA CARGA — la
                // causa raíz de los márgenes muertos medidos (258 px
                // arriba / 300+ abajo): las variables --sa-* nacían a
                // cero hasta onPageFinished y las barras del shell no
                // reservaban NADA (h-dvh + nv-safe-* con 0). Con la
                // huella reseteada aquí, el envío es inmediato.
                _insetsHuella = ""
                empujarInsetsBrasas()
                // v15.9.4 · FIX 1 «EL BORDE DEL ARRANQUE»: el usuario veía
                // el exceso de borde SOLO al abrir el Navegante — el
                // primer render de BRASAS ocurría con --sa-* vacías porque
                // el push viaja en el listener de insets (que ya corrió).
                // Refuerzo: reinyección diferida también en el arranque
                // de la CASA (el DOM React monta 1-3 s después).
                if (url.contains("127.0.0.1") || url.contains("localhost")) {
                    for (t in longArrayOf(300, 900, 1800, 3600)) {
                        main.postDelayed({
                            try { empujarInsetsBrasas() } catch (_: Exception) {}
                        }, t)
                    }
                }
                if (prefs.getString("huella", "1") == "1" &&
                    url.startsWith("http") && !url.contains("127.0.0.1")
                ) {
                    try { view.evaluateJavascript(FP_JS, null) } catch (_: Exception) {}
                }
                super.onPageStarted(view, url, favicon)
            }

            override fun onPageFinished(view: WebView, url: String) {
                barraProgreso.visibility = View.GONE
                // BRASAS respira (y NO es la página de duelo): el puente
                // en caliente queda armado.
                brasasCargada = !enDuelo &&
                    (url.contains("127.0.0.1") || url.contains("localhost"))
                if (brasasCargada) {
                    try { view.evaluateJavascript(FP_JS, null) } catch (_: Exception) {}
                    // v15.9.3 · LOS GESTOS — misma vida que los insets:
                    // la inyección se repite diferida porque React monta
                    // el DOM vivo 1-3 s DESPUÉS del esqueleto SSR.
                    try { view.evaluateJavascript(GESTOS_JS, null) } catch (_: Exception) {}
                    try { view.evaluateJavascript(ESCUDO_OFF_JS, null) } catch (_: Exception) {}
                    try { view.evaluateJavascript(LLAMA_JS, null) } catch (_: Exception) {}
                    // v17.5.0→v17.6.0 — el espejo (el estado) y la burbuja
                    // clonada del SPA viajan a las páginas; sembrada la
                    // burbuja, el estado vivo se empuja.
                    try { view.evaluateJavascript(TIMER_ESPEJO_JS, null) } catch (_: Exception) {}
                    try { view.evaluateJavascript(BURBUJA_JS, null) } catch (_: Exception) {}
                    main.postDelayed({
                        try { empujarBurbujaWeb() } catch (_: Exception) {}
                    }, 400)
                    for (t in longArrayOf(1200, 3000, 5500)) {
                        main.postDelayed({
                            try { brasas.evaluateJavascript(GESTOS_JS, null) } catch (_: Exception) {}
                            try { brasas.evaluateJavascript(ESCUDO_OFF_JS, null) } catch (_: Exception) {}
                            try { brasas.evaluateJavascript(LLAMA_JS, null) } catch (_: Exception) {}
                            try { brasas.evaluateJavascript(TIMER_ESPEJO_JS, null) } catch (_: Exception) {}
                        }, t)
                    }
                    // v14.2.2: tras cada carga, los insets viajan de
                    // nuevo (recarga = variables CSS a cero → re-inyectar).
                    empujarInsetsBrasas()
                    // v15.9.1 · LA HIDRATACIÓN TARDA — onPageFinished llega
                    // al esqueleto SSR: React monta el switcher y el newtab
                    // 1-3 s DESPUÉS, y las clases de elasticidad (nv-newtab-col,
                    // data-nv-root) no existían todavía. La inyección se repite
                    // diferida hasta que el DOM vivo esté — la cura real de los
                    // «bordes excesivos» que seguían vivos en las capturas.
                    for (t in longArrayOf(800, 2000, 4000)) {
                        main.postDelayed({
                            try { empujarInsetsBrasas() } catch (_: Exception) {}
                        }, t)
                    }
                }
                super.onPageFinished(view, url)
            }

            override fun onReceivedError(
                view: WebView, request: WebResourceRequest,
                error: android.webkit.WebResourceError
            ) {
                if (!request.isForMainFrame) return
                val url = request.url.toString()
                // La casa no responde → el duelo con REINTENTAR (nunca 404).
                enDuelo = true
                view.loadDataWithBaseURL(
                    url, paginaDuelo(url, brasasUrl), "text/html", "utf-8", brasasUrl)
            }
        }

        wv.webChromeClient = object : WebChromeClient() {

            override fun onProgressChanged(view: WebView, newProgress: Int) {
                barraProgreso.progress = newProgress
                if (newProgress >= 100) barraProgreso.visibility = View.GONE
            }

            /** target=_blank / window.open que BRASAS no intercepta: la
                ventana nace como PESTAÑA de BRASAS (postMessage) con la
                puerta por delante — o en la capa real si el gate manda. */
            override fun onCreateWindow(
                view: WebView, isDialog: Boolean, isUserGesture: Boolean,
                resultMsg: Message
            ): Boolean {
                try {
                    val tmp = WebView(this@NaveganteActivity)
                    // v15.9.4 · FIX 5: la ventana SOLO-CERRAR moría porque
                    // el mensaje del _blank depende del primer
                    // shouldOverrideUrlLoading — que NO llega con
                    // window.open vacío, redirects JS o about:blank.
                    // Cura: capturar TAMBIÉN onPageStarted (cubre el
                    // redirect) y un custodio que destruye el temporal
                    // pase lo que pase (nada queda colgado).
                    var yaDerivado = false
                    fun derivar(u: String) {
                        if (yaDerivado) return
                        if (u.isBlank() || u == "about:blank") return
                        yaDerivado = true
                        try {
                            (tmp.parent as? ViewGroup)?.removeView(tmp)
                            tmp.destroy()
                        } catch (_: Exception) {}
                        if (!laPuertaDejaPasar(u)) return
                        // pestaña dentro de BRASAS — su casa, sus tabs.
                        val js = "window.postMessage({type:'brasas',url:" +
                            jsonDe(u) + "},'*')"
                        try { brasas.evaluateJavascript(js, null) } catch (_: Exception) {}
                    }
                    tmp.webViewClient = object : WebViewClient() {
                        override fun shouldOverrideUrlLoading(
                            v: WebView, r: WebResourceRequest
                        ): Boolean { derivar(r.url.toString()); return true }
                        override fun onPageStarted(
                            v: WebView, url: String, favicon: android.graphics.Bitmap?
                        ) { derivar(url) }
                    }
                    val transport = resultMsg.obj as WebView.WebViewTransport
                    transport.webView = tmp
                    resultMsg.sendToTarget()
                    // el custodio: a los 4 s el temporal muere aunque
                    // nadie haya navegado (la ventana ya no existe).
                    main.postDelayed({
                        try {
                            (tmp.parent as? ViewGroup)?.removeView(tmp)
                            tmp.destroy()
                        } catch (_: Exception) {}
                    }, 4000)
                } catch (_: Exception) {}
                return true
            }

            /** El vídeo de un iframe, a pantalla completa — como siempre.
                v14.2.2 «A RAS»: la raíz ya NO tiene padding — el vídeo
                cubre TODO sin tocar nada. */
            override fun onShowCustomView(view: View, callback: WebChromeClient.CustomViewCallback) {
                try {
                    raiz.addView(view, FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
                    videoView = view
                    videoCallback = callback
                } catch (_: Exception) {}
            }

            override fun onHideCustomView() {
                try {
                    val v = videoView ?: return
                    raiz.removeView(v)
                } catch (_: Exception) {}
                try { videoCallback?.onCustomViewHidden() } catch (_: Exception) {}
                videoView = null
                videoCallback = null
            }

            override fun onGeolocationPermissionsShowPrompt(
                origin: String, callback: GeolocationPermissions.Callback
            ) {
                callback.invoke(origin, false, false)
            }
        }

        // Las descargas de BRASAS (raras: iframes) — DownloadManager.
        wv.setDownloadListener(DownloadListener { url, _, contentDisposition, mimeType, _ ->
            descargar(url, contentDisposition, mimeType)
        })
    }

    // ─────────────────────────────────────────────────────────────────
    // EL PUENTE OFICIAL — window.BrasasNative (la guía de BRASAS §5)
    // ─────────────────────────────────────────────────────────────────
    inner class BrasasNative {

        /** La web REAL en la capa nativa — con LA PUERTA y el escudo. */
        @android.webkit.JavascriptInterface
        fun openWeb(url: String) {
            main.post {
                // v16.1.1 · SOLO LA WEB (auditoría N6): la puerta dejaba
                // pasar TODO lo no-http y un file:// llegado por el
                // puente cargaba en la capa real con JS activo. La capa
                // es para la web: http/https y nada más.
                val u = Uri.parse(url)
                val scheme = u.scheme?.lowercase() ?: ""
                if (scheme != "http" && scheme != "https") return@post
                abrirCapaReal(url)
            }
        }

        /** v15.13.0 · LA CAPA SE APARTA — cuando BRASAS abre un panel
            (ajustes, marcadores, historial, descargas) o cualquier
            sheet, la capa real nativa se cierra: el panel respira
            por debajo de las barras como debe, sin la web tapando. */
        @android.webkit.JavascriptInterface
        fun closeCapa() {
            main.post {
                try { cerrarCapaReal() } catch (_: Exception) {}
            }
        }

        /** v15.19.3 · AUD-1 · VELAR LA CAPA — ocultar sin matar:
            los overlays de BRASAS (conmutador, paneles, hojas,
            sugerencias del omnibar, buscar) velan la capa nativa;
            al cerrarse, VUELVE con su página viva (nada de
            about:blank: la web no se pierde jamás por abrir un
            menú). */
        @android.webkit.JavascriptInterface
        fun velarCapa(oculta: Boolean) {
            main.post {
                try {
                    val c = capaReal ?: return@post
                    c.visibility = if (oculta) View.INVISIBLE else View.VISIBLE
                    // v17.6.0 — al velar la capa, la burbuja viaja a la
                    // página; al volver, la ventana original del SPA manda.
                    try { empujarBurbujaWeb() } catch (_: Exception) {}
                } catch (_: Exception) {}
            }
        }

        /// v17.5.0→v17.6.0 · EL TEMPORIZADOR CUENTA — BRASAS le pasa la
        /// etiqueta viva de su ventana («Temporizador · quedan X») y si
        /// urge (≤120 s, su clase nv-timer-urgent). Deduplicado: sin
        /// cambios, cero trabajo nativo. La PRIMERA etiqueta vista
        /// enseña el total (para el anillo de progreso de la burbuja).
        @android.webkit.JavascriptInterface
        fun timerEspejo(etiqueta: String, urgente: Int) {
            val u = urgente == 1
            main.post {
                val st = estadoTimer
                if (st != null && st.first == etiqueta && st.second == u) return@post
                if (st == null) timerTotalSeg = segunderDe(etiqueta)
                estadoTimer = etiqueta to u
                try { empujarBurbujaWeb() } catch (_: Exception) {}
            }
        }

        /// El temporizador murió (o lo pararon): la burbuja baja.
        @android.webkit.JavascriptInterface
        fun timerEspejoFin() {
            main.post {
                if (estadoTimer != null) {
                    estadoTimer = null
                    timerTotalSeg = 0
                    try { quitarBurbujaWeb() } catch (_: Exception) {}
                }
            }
        }

        /** La vista de escritorio — cambia el UA de las dos capas. */
        @android.webkit.JavascriptInterface
        fun setDesktopMode(enabled: Boolean) {
            main.post { aplicarEscritorio(enabled) }
        }

        @android.webkit.JavascriptInterface
        fun nivelFuego(): Int {
            return try {
                val p = getSharedPreferences("FlutterSharedPreferences", MODE_PRIVATE)
                p.getInt("flutter.fuego_intensidad", 45)
            } catch (_: Exception) { 45 }
        }

        /** El navegador del sistema — la mano larga. */
        @android.webkit.JavascriptInterface
        fun openExternal(url: String) {
            main.post {
                try {
                    // v16.1.1 · LA MANO LARGA CON CANDADO (auditoría N5):
                    // el puente está expuesto también a iframes remotos de
                    // la web embebida — antes cualquier URI (intent://,
                    // file://, content://) se lanzaba con ACTION_VIEW.
                    // Ahora sólo puede abrir la web de verdad.
                    val u = Uri.parse(url)
                    val scheme = u.scheme?.lowercase() ?: ""
                    if (scheme != "http" && scheme != "https") return@post
                    // v16.2.0 · §5 (H-04 Fase 3): la PUERTA decide antes
                    // de exportar la tentación al navegador externo — un
                    // iframe malicioso no puede librarse del peaje
                    // abriendo Chrome por el puente.
                    if (!laPuertaDejaPasar(url)) return@post
                    startActivity(
                        Intent(Intent.ACTION_VIEW, Uri.parse(url))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                } catch (_: Exception) {}
            }
        }

        /**
         * v14.4 · EL COMPARTIR DE VERDAD (portado de la v14.3.0):
         * en la WebView del APK ni navigator.share ni el portapapeles
         * viven — el botón «Compartir» del menú moría en silencio.
         * Ahora comparte como cualquier app de Android (WhatsApp,
         * Telegram, correo…) vía ACTION_SEND con chooser. El puente
         * llega en hilo de la WebView: se resuelve aquí y se lanza
         * en el hilo principal.
         */
        /** v15.11.0 · LA GEOMETRÍA DECLARADA — BRASAS mide sus propias
            barras (omnibar arriba, toolbar abajo, con sus --sa-*
            insets ya aplicados) y declara el rectángulo de contenido:
            ahí nace la capa real, exactamente donde vive el iframe
            de una pestaña normal. Top = fin de la barra superior;
            bottom = inicio de la barra inferior (en px de pantalla). */
        @android.webkit.JavascriptInterface
        fun capaRect(topPx: Int, bottomPx: Int) {
            main.post {
                try {
                    // v15.19.3 · LA DENSIDAD — BRASAS mide en px CSS
                    // (dp visuales del viewport); los margins de la
                    // vista son px FÍSICOS. Sin esta multiplicación la
                    // capa nacía ~3× corta en densidad 3 y tapaba el
                    // omnibar (vídeo 17:14, F/G). El contrato queda:
                    // capaRect declara el rectángulo en px CSS y EL
                    // NATIVO lo viste a física de pantalla.
                    val d = resources.displayMetrics.density
                    aplicarGeometriaCapa(
                        (topPx * d).toInt().coerceAtLeast(0),
                        (bottomPx * d).toInt().coerceAtLeast(0)
                    )
                } catch (_: Exception) {}
            }
        }

        /** v15.16.0 · LA LECTURA DE VERDAD — el chip «Modo lectura»
            (y todo lo que pida lectura) abre la pestaña READER de
            BRASAS: el texto limpio del /api/reader de la casa (sin
            anuncios, sin desorden). La v15.11 llamaba abrirCapaReal
            — la web NORMAL con anuncios — y el modo «nunca iba».
            Hoy la pestaña nace con viewMode reader (el bundle ya
            acepta viewMode en el mensaje) y el velo del peaje sigue
            mandando (la puerta se respeta también al leer). */
        @android.webkit.JavascriptInterface
        fun openReader(url: String) {
            main.post {
                try {
                    // v16.2.2 · F4.2: mismo candado que openWeb — la puerta
                    // devuelve true para lo no-http y una URL data:/javascript:
                    // viajaba al bundle como pestaña.
                    val u0 = Uri.parse(url)
                    val s0 = u0.scheme?.lowercase() ?: ""
                    if (s0 != "http" && s0 != "https") return@post
                    if (!laPuertaDejaPasar(url)) return@post
                    val js = "window.postMessage({type:'brasas',url:" +
                        jsonDe(url) + ",viewMode:'reader'},'*')"
                    brasas.evaluateJavascript(js, null)
                } catch (_: Exception) {}
            }
        }

        /** v15.19 · S6 · COPIAR DE VERDAD: el portapapeles de la
            WebView (navigator.clipboard) no vive sin gesto de usuario
            en muchos shells — el puente lo hace nativo y sin teatro.
            v16.2.1 · F4.1 §9 (endurecimiento del puente): el puente
            está expuesto a TODOS los frames de BRASAS, incluidos los
            iframes REMOTOS de las pestañas — un iframe cualquiera ya
            podía escribir TEXTO ARBITRARIO en el portapapeles (sin
            gesto: escalada real). El puente sólo copia DIRECCIONES
            web (http/https), que es su único uso legítimo (los ítems
            «Copiar dirección del enlace/imagen» del menú). */
        @android.webkit.JavascriptInterface
        fun copyText(text: String): Boolean {
            return try {
                val u = Uri.parse(text)
                val s = u.scheme?.lowercase() ?: ""
                if (s != "http" && s != "https") return false
                val cm = getSystemService(Context.CLIPBOARD_SERVICE) as android.content.ClipboardManager
                cm.setPrimaryClip(
                    android.content.ClipData.newPlainText("enlace", text)
                )
                true
            } catch (_: Exception) {
                false
            }
        }

        /** v15.19 · S6 · abrir en ventana nueva cuando el dispositivo
            lo permita (multi-ventana / split-screen): como Chrome en
            tablets y foldables; en telefono sin multi-ventana cae a pestaña nueva. */
        @android.webkit.JavascriptInterface
        fun openInNewWindow(url: String): Boolean {
            return try {
                // v16.1.2 · LA MISMA LEY (adversarial H4): la ventana
                // nueva sólo abre la web de verdad (http/https) — antes
                // un fuego_url arbitrario desde un iframe remoto podía
                // spawn de tareas con cualquier contenido.
                val u = Uri.parse(url)
                val s = u.scheme?.lowercase() ?: ""
                if (s != "http" && s != "https") return false
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N &&
                    !isInMultiWindowMode &&
                    getSystemService(android.app.ActivityManager::class.java)
                        ?.isLowRamDevice == true
                ) return false
                val i = Intent(this@NaveganteActivity, NaveganteActivity::class.java)
                i.putExtra("fuego_url", url)
                i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_LAUNCH_ADJACENT)
                startActivity(i)
                true
            } catch (_: Exception) {
                false
            }
        }

        @android.webkit.JavascriptInterface
        fun share(url: String, title: String): Boolean {
            return try {
                // v16.2.1 · F4.1 §9 (endurecimiento del puente): mismo
                // candado que copyText — un iframe remoto podía lanzar
                // un chooser con TEXTO arbitrario (phishing por
                // compartir). El puente comparte DIRECCIONES web; el
                // título viaja recortado (etiqueta, no manifiesto).
                val u = Uri.parse(url)
                val s = u.scheme?.lowercase() ?: ""
                if (s != "http" && s != "https") return false
                val send = Intent(Intent.ACTION_SEND).apply {
                    type = "text/plain"
                    putExtra(Intent.EXTRA_TEXT, url)
                    if (title.isNotBlank()) putExtra(
                        Intent.EXTRA_SUBJECT, title.take(120))
                }
                val chooser = Intent.createChooser(send, "Compartir")
                chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                main.post {
                    try { startActivity(chooser) } catch (_: Exception) {}
                }
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    fun aplicarEscritorio(enabled: Boolean) {
        escritorio = enabled
        try {
            prefs.edit().putString("escritorio", if (enabled) "1" else "0").apply()
        } catch (_: Exception) {}
        try {
            brasas.settings.userAgentString =
                if (enabled) UA_ESCRITORIO
                else android.webkit.WebSettings.getDefaultUserAgent(this).replace("; wv)", ")")
            webReal?.settings?.userAgentString =
                if (enabled) UA_ESCRITORIO
                else android.webkit.WebSettings.getDefaultUserAgent(this).replace("; wv)", ")")
        } catch (_: Exception) {}
    }

    // ─────────────────────────────────────────────────────────────────
    // LA CAPA REAL — la web que BRASAS manda afuera (ventana real).
    // ─────────────────────────────────────────────────────────────────
    @SuppressLint("SetJavaScriptEnabled")
    fun abrirCapaReal(url: String) {
        // v16.1.2 · CHOKEPOINT DE SCHEME (adversarial H1/H3): TODA carga
        // de la capa real pasa por aquí — incluida la que llega de
        // shouldOverrideUrlLoading, que antes dejaba pasar data:/blob:
        // porque la puerta sólo vigilaba http. La capa es para LA WEB:
        // http/https y nada más (mismo candado que el puente).
        val u0 = Uri.parse(url)
        val s0 = u0.scheme?.lowercase() ?: ""
        if (s0 != "http" && s0 != "https") return
        // LA PUERTA primero — la ley no se negocia.
        if (!laPuertaDejaPasar(url)) return
        ultimoDominio = hostDe(url) ?: ""

        val contenedor = capaReal ?: construirCapaReal().also { capaReal = it }
        if (contenedor.parent == null) {
            // v15.11.0 · EL NAVEGANTE ÚNICO — la capa real nace
            // DEBAJO de las barras de BRASAS (omnibar arriba,
            // toolbar abajo), cubriendo el MISMO rectángulo que
            // ocupa el iframe de una pestaña normal. Ya no es una
            // «página aparte con su ✕»: es la pestaña de BRASAS
            // cuyo contenido respira en nativo. La geometría la
            // declara BRASAS por el puente (medirYDeclararCapa):
            // mientras llega, nace a ras de contenido por defecto.
            raiz.addView(contenedor, FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
            contenedor.alpha = 0f
            contenedor.animate().alpha(1f).setDuration(200).start()
            medirYDeclararCapa()
        }
        val w = webReal ?: return
        w.loadUrl(url)
        // v16.2.1 · F4.1 §3: si ESTE destino es web enemiga, la capa
        // queda bajo la vigilancia de su pase — vencido (y sin peaje
        // de host respirando), la capa se cierra y la carta decide.
        val hostDestino = hostDe(url) ?: ""
        if (try { NavegantePrefs.esWebEnemiga(hostDestino) } catch (_: Exception) { false }) {
            arrancarVigiaPaseWeb(hostDestino, url)
        } else {
            detenerVigiaPaseWeb()
        }
        // v17.6.0 — la página llega: la burbuja del temporizador viaja
        // con ella (si el temporizador de la casa corre).
        try { empujarBurbujaWeb() } catch (_: Exception) {}
    }

    /** v15.11.0 · LA GEOMETRÍA DECLARADA POR BRASAS — la capa real
        cubre exactamente el rectángulo del contenido de la pestaña
        (donde vive el iframe). BRASAS mide su propio layout (sus
        barras + insets --sa-*) y nos lo declara en px reales de
        pantalla; el nativo aplica MARGEN (nunca padding: la web pinta
        su fondo a sangre completa — la ley de la v15.8). Defensivo
        por naturaleza: si el puente no responde en 900ms, la capa
        respira con la geometría por defecto (bajo la barra superior,
        sobre la inferior, medidas del banco 88/79 escaladas por
        densidad — la casa nunca se queda sin navegador). */
    /** v15.19.3+ · §3C · EL HANDOFF DE LA ROSA — la rosa-mini de
        v15.7.0 (verbatim, NaveganteRosas.kt) centrada sobre el
        arranque mientras BRASAS canta su búsqueda; se desvanece a
        los ~1,4 s. Nada de pantallas negras: la casa sigue debajo. */
    // v16 · r21 (§9.3): entrada DIRECTA — sin llama/velo/intersticial de
    // apertura en el arranque. La función física se conserva: la brújula
    // de BÚSQUEDA (§5) se invoca desde el flujo de búsqueda, no aquí.
    fun mostrarRosaHandoff() {
        try {
            if (::rosaHandoff.isInitialized && rosaHandoff.parent != null) return
            val velo = android.widget.FrameLayout(this).apply {
                setBackgroundColor(android.graphics.Color.TRANSPARENT)
                isClickable = false
            }
            val rosa = RosaMiniView(this, dp(72).toFloat())
            velo.addView(rosa, android.widget.FrameLayout.LayoutParams(
                dp(72), dp(72), android.view.Gravity.CENTER
            ))
            rosaHandoff = velo
            raiz.addView(velo, android.widget.FrameLayout.LayoutParams(
                android.widget.FrameLayout.LayoutParams.MATCH_PARENT,
                android.widget.FrameLayout.LayoutParams.MATCH_PARENT
            ))
            velo.animate().alpha(0f).setDuration(260).setStartDelay(1150)
                .withEndAction { try { raiz.removeView(velo) } catch (_: Exception) {} }
                .start()
        } catch (_: Exception) {}
    }

    fun medirYDeclararCapa() {
        val js = """
            (function(){
              var r = null;
              var c = document.querySelector('.nv-content, [class*="pt-["][class*="pb-"]');
              var top = document.querySelector('.nv-safe-top');
              var bot = document.querySelector('.nv-safe-bottom');
              function px(el){ if(!el) return -1; var b = el.getBoundingClientRect();
                return {t: Math.round(b.top), h: Math.round(b.height)}; }
              var T = px(top), B = px(bot);
              // v15.19.3 · EL BOTTOM HONESTO — lo que el nativo necesita
              // es la ALTURA del hueco inferior (innerHeight - B.t), no
              // el offset del toolbar desde el techo. Con sanidad: si la
              // medida no es un rectángulo creíble, el puente calla y
              // manda el Plan B (88/79 + insets).
              var bh = window.innerHeight - B.t;
              if (T.h > 0 && B.h > 0 && T.t + T.h < B.t && bh > 24) {
                window.__fuegoCapaRect = {top: T.t + T.h, bottom: bh};
                try { window.BrasasNative && window.BrasasNative.capaRect &&
                      window.BrasasNative.capaRect(T.t + T.h, bh); } catch(e) {}
              }
            })()
        """.trimIndent()
        try { brasas.evaluateJavascript(js, null) } catch (_: Exception) {}
        // Plan B: geometría por defecto a los 900ms si el puente calla.
        // v15.19.3 · CON INSETS REALES — 88/79 son la CARNE de las barras
        // (medidas del banco, sin insets); el margin físico va del BORDE
        // de la pantalla: hay que sumar la barra de estado arriba y el
        // gesto inferior abajo, o la capa nace bajo la cámara.
        main.postDelayed({
            if (capaReal?.parent != null && margenCapaTop < 0) {
                aplicarGeometriaCapa(dp(88) + insetsTop, dp(79) + insetsBottom)
            }
        }, 900)
    }

    /** v15.11.0 · El margen medido de la capa (negativo = sin medir). */
    var margenCapaTop: Int = -1
    var margenCapaBottom: Int = -1

    /** v15.11.0 · Aplica la geometría DECLARADA (margins, no padding). */
    fun aplicarGeometriaCapa(topDp: Int, bottomDp: Int) {
        val c = capaReal ?: return
        // v16.2.2 · F4.2 (P2, phishing por geometría): el puente está
        // expuesto a iframes remotos — capaRect(0,0) cubría el omnibar de
        // BRASAS (capa fullscreen sin barra de URL). CLAMP: la capa real
        // nunca respira por encima de las barras mínimas del banco.
        val topClamp = topDp.coerceAtLeast(dp(40))
        val bottomClamp = bottomDp.coerceAtLeast(dp(20))
        margenCapaTop = topClamp
        margenCapaBottom = bottomClamp
        val lp = c.layoutParams as? FrameLayout.LayoutParams ?: return
        lp.topMargin = topClamp
        lp.bottomMargin = bottomClamp
        c.layoutParams = lp
    }

    @SuppressLint("SetJavaScriptEnabled")
    fun construirCapaReal(): FrameLayout {
        val contenedor = FrameLayout(this).apply {
            setBackgroundColor(NavUi.cBg)
            isClickable = true
        }

        // LA WEB de la capa real.
        val wv = WebView(this).apply {
            setBackgroundColor(NavUi.cBg)
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.javaScriptCanOpenWindowsAutomatically = false
            settings.setSupportMultipleWindows(false)
            settings.mediaPlaybackRequiresUserGesture = true
            settings.loadWithOverviewMode = true
            settings.useWideViewPort = true
            // v16.1.2 (adversarial H7): la capa real tampoco carga
            // file:// ni content:// — sólo la web (http/https).
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.builtInZoomControls = false
            settings.displayZoomControls = false
            settings.textZoom = NavegantePrefs.zoom(prefs)
            settings.userAgentString =
                if (escritorio) UA_ESCRITORIO
                else settings.userAgentString.replace("; wv)", ")")
        }
        webReal = wv
        try {
            // v16.2.1 · F4.1 §9: cookies de terceros APAGADAS también
            // en la capa real (antes ON de fábrica — contraria a la
            // identidad anti-rastreo del Navegante).
            val cm = CookieManager.getInstance()
            cm.setAcceptThirdPartyCookies(wv, false)
        } catch (_: Exception) {}

        wv.webViewClient = object : WebViewClient() {

            override fun shouldOverrideUrlLoading(
                view: WebView, request: WebResourceRequest
            ): Boolean {
                // La puerta juzga CADA frontera nueva.
                // v16.1.2 (revisión E5): también el SCHEME — la puerta
                // devolvía true para todo lo no-http y un redirect
                // data:/blob: DENTRO de la capa real seguía cargando
                // con JS activo. La capa sólo respira web.
                val u = request.url.toString()
                val s = request.url.scheme?.lowercase() ?: ""
                if (s != "http" && s != "https") return true
                if (!laPuertaDejaPasar(u)) return true
                return false
            }

            override fun shouldInterceptRequest(
                view: WebView, request: WebResourceRequest
            ): WebResourceResponse? {
                val host = request.url.host ?: ""
                if (host.isEmpty() || host == "127.0.0.1" || host == "localhost")
                    return null
                if (Escudo.bloquea(this@NaveganteActivity, prefs, host)) {
                    bloqueos++
                    NavegantePrefs.sumarEscudo(prefs, 1)
                    return respuestaVacia()
                }
                // v15.18 · D11 · LA PUERTA también vigila los iframes
                // de la capa real (misma ley que BRASAS).
                if (!laPuertaDejaPasar("https://$host/", silencioso = true)) {
                    return respuestaVacia()
                }
                return null
            }

            override fun onPageStarted(
                view: WebView, url: String, favicon: android.graphics.Bitmap?
            ) {
                barraRealProgreso?.visibility = View.VISIBLE
                ultimoDominio = hostDe(url) ?: ""
                // v16.2.2 · F4.2 (P2-2): el vigía del pase web se RE-ARMA con
                // cada página — antes sólo se armaba en abrirCapaReal y una
                // navegación interna (clic/redirect) dejaba al vigía en el
                // host ANTERIOR: falsos cierres y carta por el host equivocado.
                // v17.9.0 · REVISIÓN ADVERSARIAL: este bloque vivía TRES veces
                // (parches apilados por copy-paste — el mismo vigía se armaba
                // y desarmaba tres veces por página). Una sola verdad queda.
                try {
                    val hostNuevo = hostDe(url) ?: ""
                    if (hostNuevo.isNotEmpty() &&
                        NavegantePrefs.esWebEnemiga(hostNuevo)) {
                        arrancarVigiaPaseWeb(hostNuevo, url)
                    } else {
                        detenerVigiaPaseWeb()
                    }
                } catch (_: Exception) {}
                if (prefs.getString("huella", "1") == "1" &&
                    url.startsWith("http") && !url.contains("127.0.0.1")
                ) {
                    try { view.evaluateJavascript(FP_JS, null) } catch (_: Exception) {}
                }
                // v15.16.0 · EL MENÚ CONTEXTUAL TAMBIÉN EN LA CAPA REAL
                // (orden del Director: «como los mejores navegadores»).
                // GESTOS_JS trae el long-press de enlaces (pestaña
                // nueva / grupo / capa real / compartir / copiar), el
                // swipe-down de sheets y el vigilante de iframes.
                if (url.startsWith("http")) {
                    try { view.evaluateJavascript(GESTOS_JS, null) } catch (_: Exception) {}
                    // v17.6.0 · la burbuja del temporizador también nace
                    // en la capa real (la página visitada).
                    try { view.evaluateJavascript(BURBUJA_JS, null) } catch (_: Exception) {}
                    main.postDelayed({
                        try { empujarBurbujaWeb() } catch (_: Exception) {}
                    }, 600)
                }
                super.onPageStarted(view, url, favicon)
            }

            override fun onPageFinished(view: WebView, url: String) {
                barraRealProgreso?.visibility = View.GONE
                // v10 · el historial del Navegante (la casa recuerda).
                try {
                    NavegantePrefs.apuntarVisita(prefs, url, hostDe(url) ?: url)
                } catch (_: Exception) {}
                super.onPageFinished(view, url)
            }

            override fun onReceivedError(
                view: WebView, request: WebResourceRequest,
                error: android.webkit.WebResourceError
            ) {
                if (!request.isForMainFrame) return
                val url = request.url.toString()
                view.loadDataWithBaseURL(
                    url, paginaDuelo(url, url), "text/html", "utf-8", url)
            }

            override fun onRenderProcessGone(
                view: WebView, detail: android.webkit.RenderProcessGoneDetail
            ): Boolean {
                try { (view.parent as? ViewGroup)?.removeView(view) } catch (_: Exception) {}
                try { view.destroy() } catch (_: Exception) {}
                webReal = null
                capaReal?.let { c ->
                    try { raiz.removeView(c) } catch (_: Exception) {}
                }
                capaReal = null
                return true
            }
        }

        wv.webChromeClient = object : WebChromeClient() {
            override fun onProgressChanged(view: WebView, newProgress: Int) {
                barraRealProgreso?.progress = newProgress
                if (newProgress >= 100) barraRealProgreso?.visibility = View.GONE
            }

            override fun onShowCustomView(view: View, callback: WebChromeClient.CustomViewCallback) {
                try {
                    raiz.addView(view, FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
                    videoView = view
                    videoCallback = callback
                } catch (_: Exception) {}
            }

            override fun onHideCustomView() {
                try {
                    val v = videoView ?: return
                    raiz.removeView(v)
                } catch (_: Exception) {}
                try { videoCallback?.onCustomViewHidden() } catch (_: Exception) {}
                videoView = null
                videoCallback = null
            }
        }

        wv.setDownloadListener(DownloadListener { url, _, contentDisposition, mimeType, _ ->
            descargar(url, contentDisposition, mimeType)
        })

        contenedor.addView(wv, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))

        // ── v15.11.0 · EL NAVEGANTE ÚNICO ──
        // El chrome nativo (‹ dominio ✕) MUERE para siempre: era una
        // «página aparte» sin el navegador. La capa real ES la pestaña
        // de BRASAS — sus barras (omnibar 88px arriba con el dominio
        // vivo, toolbar 79px abajo) siguen visibles y táctiles. La
        // geometría la aplica medirYDeclararCapa() por MARGEN sobre
        // el contenedor; la web pinta a sangre completa su rectángulo.
        wv.layoutParams = FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        wv.translationY = 0f
        wv.setPadding(0, 0, 0, 0)

        // El pelo de progreso — ahora al ras de ARRIBA del rectángulo
        // de la capa (bajo el omnibar de BRASAS, como el iframe de
        // BRASAS lo pinta sobre sí mismo).
        barraRealProgreso = ProgressBar(
            this, null, android.R.attr.progressBarStyleHorizontal
        ).apply {
            max = 100
            progressTintList = ColorStateList.valueOf(NavUi.cEmber)
            progressBackgroundTintList = ColorStateList.valueOf(Color.TRANSPARENT)
            layoutParams = FrameLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(2), Gravity.TOP)
        }
        contenedor.addView(barraRealProgreso)

        return contenedor
    }

    /** v14.2.2 «A RAS» · Si los insets llegan (o cambian) con la
        capa real ya vestida, su chrome se re-viste (la cámara nunca
        se come el ATRÁS · dominio · CERRAR).
        v15.0.0 · el padding de la web YA NO se adivina aquí: el
        layout-listener del col mide su altura real y la aplica
        (cambio de insets → chrome re-rellena → col re-layouta →
        listener aplica la medida). Una sola verdad, medida. */
    fun vestirCapaRealConInsets() {
        // v15.11.0 · sin chrome nativo: los insets cambiantes se
        // re-miden por el puente de BRASAS (medirYDeclararCapa).
        if (capaReal?.parent != null) medirYDeclararCapa()
    }

    fun cerrarCapaReal() {
        detenerVigiaPaseWeb() // v16.2.1 · §3: sin capa no hay pase que vigilar
        // v17.6.0 — la burbuja se retira con la capa: en la home manda
        // la ventana original del SPA.
        try { quitarBurbujaWeb() } catch (_: Exception) {}
        val c = capaReal ?: return
        try {
            webReal?.apply { stopLoading(); loadUrl("about:blank") }
        } catch (_: Exception) {}
        c.animate().alpha(0f).setDuration(180).withEndAction {
            try { raiz.removeView(c) } catch (_: Exception) {}
        }.start()
    }

    // ─────────────────────────────────────────────────────────────────
    // v17.6.0 · LA BURBUJA DEL TEMPORIZADOR (orden del Director: fuera
    // el espejo nativo duplicado — la burbuja del SPA viaja contigo)
    // ─────────────────────────────────────────────────────────────────
    /// ¿La capa real vela una página AHORA? (viva, presente y visible)
    fun capaRealVisible(): Boolean = try {
        val c = capaReal
        c != null && c.parent != null && c.visibility == View.VISIBLE
    } catch (_: Exception) { false }

    /// El estado vivo llega a la PÁGINA abierta: la burbuja que se ve
    /// es el clon píxel a píxel de la del SPA (misma píldora, mismo
    /// anillo de progreso, misma animación de urgencia), montada por
    /// BURBUJA_JS dentro de la propia página — y ARRASTRABLE, como
    /// las burbujas de los mejores navegadores. En la home manda la
    /// original del SPA (nunca hay dos relojes).
    fun empujarBurbujaWeb() {
        val st = estadoTimer
        val web = webReal
        if (web == null || st == null || !capaRealVisible()) {
            quitarBurbujaWeb()
            return
        }
        try {
            val etiqueta = st.first.replace("\\", "\\\\").replace("'", "\'")
            val pct = String.format(Locale.US, "%.3f", pctTimer())
            web.evaluateJavascript(
                "window.__fuegoTimerSet&&window.__fuegoTimerSet('" + etiqueta +
                    "'," + (if (st.second) 1 else 0) + "," + pct + ")", null)
        } catch (_: Exception) {}
    }

    /// La burbuja se retira de la página (la capa se cierra o el
    /// temporizador murió): su fade de 260 ms, como todo lo que nace.
    fun quitarBurbujaWeb() {
        val web = webReal ?: return
        try {
            web.evaluateJavascript(
                "window.__fuegoTimerSet&&window.__fuegoTimerSet(null)", null)
        } catch (_: Exception) {}
    }

    /// «Temporizador · quedan 12:34» → segundos (para el anillo).
    fun segunderDe(etiqueta: String): Int = try {
        val m = Regex("(\\d{1,2}):(\\d{2})(?::(\\d{2}))?").find(etiqueta)
        if (m == null) 0 else {
            val g = m.groupValues
            if (g[3].isEmpty()) g[1].toInt() * 60 + g[2].toInt()
            else g[1].toInt() * 3600 + g[2].toInt() * 60 + g[3].toInt()
        }
    } catch (_: Exception) { 0 }

    /// Progreso del anillo: 1.0 al empezar → 0.0 al acabar. El total
    /// se aprende con la PRIMERA etiqueta vista (si el espejo se
    /// engancha a mitad de cuenta, estima desde ahí — honesto).
    fun pctTimer(): Double {
        val st = estadoTimer ?: return 1.0
        if (timerTotalSeg <= 0) return 1.0
        val rest = segunderDe(st.first)
        if (rest <= 0) return 0.0
        return rest.toDouble() / timerTotalSeg
    }

    // ── v16.2.1 · F4.1 §3 — EL VIGÍA DEL PASE WEB ──────────────────
    /// ¿El minuto pagado de ESTE host respira? (misma ley que la
    /// rama 4 de laPuertaDejaPasar).
    fun peajeDeHost(hostCan: String?): Boolean = try {
        FireState.isPeajeMode() &&
            DomainRules.hostCanonico(FireState.getPeajeTargetPackage()) == hostCan
    } catch (_: Exception) { false }

    /// Arma la vigilancia del pase que cubre [host] (la capa muestra
    /// un dominio restringido CON autorización viva). Vencida la
    /// autorización: la capa se cierra y la carta nace con la URL
    /// retenida (si el usuario está mirando; si se fue, sólo se
    /// cierra — la puerta hablará a su regreso).
    fun arrancarVigiaPaseWeb(host: String, url: String) {
        detenerVigiaPaseWeb()
        val hostCan = DomainRules.hostCanonico(host) ?: host
        val vigia = object : Runnable {
            override fun run() {
                val autorizado = try {
                    ConcesionTranquila.alcanza(hostCan) || peajeDeHost(hostCan)
                } catch (_: Exception) { true } // la duda no expulsa la página
                if (!autorizado) {
                    android.util.Log.w("Fuego/Navegante",
                        "el pase de $hostCan murió — la capa real se cierra")
                    detenerVigiaPaseWeb()
                    try { cerrarCapaReal() } catch (_: Exception) {}
                    val enPantalla = naveEnPantalla
                    if (enPantalla) {
                        // La puerta vuelve a decidir — con su carta.
                        try { mostrarVeloPuerta(hostCan, url) } catch (_: Exception) {}
                    }
                    return
                }
                main.postDelayed(this, 1000)
            }
        }
        vigiaPaseWeb = vigia
        main.postDelayed(vigia, 1000)
    }

    fun detenerVigiaPaseWeb() {
        try { vigiaPaseWeb?.let { main.removeCallbacks(it) } } catch (_: Exception) {}
        vigiaPaseWeb = null
    }

    // ─────────────────────────────────────────────────────────────────
    // LA PUERTA DE DOMINIOS — LA LEY INTACTA (v10 → v14.2)
    //
    //   1) PASE VIVO (universal o «web:dominio»): la web respira.
    //   2) LA PUERTA apagada (preferencia): la web respira.
    //   3) PERMITIDO (allowlist del Director): la web respira.
    //   4) WEB ENEMIGA (peaje): «ESTO PIDE PASE» — las dosis de la
    //      casa, concedidas con LA CONCESIÓN TRANQUILA (web:dominio).
    //   5) BLOQUEADA: la puerta sin puerta.
    //   6) EL RESTO DE LA WEB: LIBRE.
    // ─────────────────────────────────────────────────────────────────
    fun laPuertaDejaPasar(url: String, silencioso: Boolean = false): Boolean {
        // v16.2.1 · F4.1 §9 (defecto B-10): el prefijo http se coteja
        // SIN distinguir mayúsculas — un «HTTP://YOUTUBE.COM» literal
        // saltaba la puerta (defensa en profundidad: Chromium suele
        // canonizar antes de llegar, pero la ley no puede depender de
        // que el visitante sea educado).
        if (!url.trim().startsWith("http", ignoreCase = true)) return true
        val host = hostDe(url) ?: return true

        // 1 · EL PASE VIVE — con SU alcance (§5(A) v16.2.0 DEFINITIVA):
        // un pase de APP abre la web entera; un pase web:dominio SOLO
        // su dominio (subdominios incluidos). NADA universal del gate.
        if (ConcesionTranquila.alcanza(host)) return true

        // 2 · LA PUERTA, apagada por el Director.
        if (prefs.getString("gate", "1") != "1") return true

        // 3 · PERMITIDO — «es mi trabajo».
        if (NavegantePrefs.esPermitido(prefs, host)) return true

        // 5 · BLOQUEADA — sin puerta.
        if (NavegantePrefs.matchDominio(host, NavegantePrefs.bloqueadas(prefs))) {
            if (!silencioso) mostrarVeloBloqueo(host)
            return false
        }

        // 4 · WEB ENEMIGA — el peaje. v16.2.0 (H-05 Fase 3): el minuto
        // pagado de ESTE host respira (peaje directo desde la carta
        // SIN_PASES con target = host).
        if (NavegantePrefs.esWebEnemiga(host)) {
            val peajeDeEsteHost = try {
                FireState.isPeajeMode() &&
                    DomainRules.hostCanonico(FireState.getPeajeTargetPackage()) ==
                    DomainRules.hostCanonico(host)
            } catch (_: Exception) { false }
            if (peajeDeEsteHost) return true
            if (!silencioso) mostrarVeloPuerta(host, url)
            return false
        }

        // 6 · EL RESTO DE LA WEB: libre.
        return true
    }

    // ── EL VELO DEL PEAJE — «ESTO PIDE PASE» ──────────────────────
    // v15.19 · S8 · UN SOLO SISTEMA: LA CARTA ORIGINAL DEL LAUNCHER.
    // El Navegante ya no mantiene una réplica propia del pase: llama
    // a PaseFlotante (EL componente de siempre — misma carta /flotante,
    // mismo contador FireState, mismas dosis, misma cuenta de 15 s) y
    // observa la concesión para abrir la web retenida. La puerta sigue
    // siendo LA LEY: nada pasa sin pase.
    fun mostrarVeloPuerta(host: String, url: String) {
        // destino retenido: la última palabra manda
        pendienteTrasPase = { abrirCapaReal(url) }
        if (veloPuerta != null) return
        // el Navegante está en pantalla: la carta no debe silenciarse
        // por la regla del Muro (P && PFg) — esta llamada ES la puerta
        // del propio Navegante.
        try { MuroService.PFg = false } catch (_: Exception) {}
        PaseFlotante.show(this, host, PaseFlotante.MODE_PASSES)
        // LA ESPERA DE LA CONCESIÓN: mientras la carta viva, el
        // Navegante vigila el pase; concedido → abre la retenida.
        // (cardTimeout: la cuenta de la carta son 15 s + aire.)
        veloPuerta = android.widget.FrameLayout(this).apply {
            visibility = View.GONE // invisible: es SOLO el centinela
        }
        main.postDelayed(object : Runnable {
            override fun run() {
                val vivo = try {
                    ConcesionTranquila.alcanza(host)
                } catch (_: Exception) { false }
                if (vivo) {
                    val accion = pendienteTrasPase
                    pendienteTrasPase = null
                    try { veloPuerta?.let { (it.parent as? ViewGroup)?.removeView(it) } } catch (_: Exception) {}
                    veloPuerta = null
                    accion?.invoke()
                } else if (PaseFlotante.estaViva()) {
                    main.postDelayed(this, 400)
                } else {
                    // la carta murió sin pase: puerta cerrada, nada se abre
                    try { veloPuerta?.let { (it.parent as? ViewGroup)?.removeView(it) } } catch (_: Exception) {}
                    veloPuerta = null
                    pendienteTrasPase = null
                }
            }
        }, 600)
        /* v15.19 · S8 · LA RÉPLICA MUERE: la carta original
           (PaseFlotante) es la única puerta visible. Este método ya
           solo llama a la carta y espera la concesión (arriba). */
    }

    fun quitarVeloPuerta() {
        // v15.19 · AUD-5 · sin réplica no hay vista que animar: el
        // centinela es un marcador — se limpia y listo.
        pendienteTrasPase = null
        veloPuerta = null
    }

    // ── EL VELO DE BLOQUEO — la puerta sin puerta. ──
    fun mostrarVeloBloqueo(host: String) {
        if (veloBloqueo != null) return
        val velo = FrameLayout(this).apply {
            setBackgroundColor(Color.parseColor("#f2040404"))
            isClickable = true
        }
        val col = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            // v14.2.2 «A RAS»: bajo la cámara, sobre el gesto.
            setPadding(dp(34), insetsTop, dp(34), insetsBottom)
        }
        col.addView(TextView(this).apply {
            text = "ESTA WEB NO PASA"
            textSize = 10f
            setTextColor(NavUi.cRojo)
            letterSpacing = 0.25f
            typeface = FuegoBrand.soraMedium(context)
        })
        col.addView(TextView(this).apply {
            text = host
            textSize = 15f
            setTextColor(NavUi.cInk)
            typeface = FuegoBrand.soraLight(context)
            setPadding(0, dp(10), 0, 0)
        })
        col.addView(NavUi.boton(this, "VOLVER", "primario", 10.5f).apply {
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT
            ).apply { topMargin = dp(24) }
            setOnClickListener {
                try { raiz.removeView(velo) } catch (_: Exception) {}
                veloBloqueo = null
            }
        })
        velo.addView(col, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        raiz.addView(velo, FrameLayout.LayoutParams(
            ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
        veloBloqueo = velo
    }

    // ─────────────────────────────────────────────────────────────────
    // EL ATRÁS DE SIEMPRE — panel → velos → vídeo → capa real → BRASAS
    // v14.5: el ATRÁS es DESHACER y, en la raíz, SALIR — como en
    // cualquier app: navega hacia atrás por el historial y, si no
    // queda nada que deshacer, vuelve a la casa (finish).
    // v17.7 · EL PASO CERO: el panel del bundle (Menú/Ajustes/sheet)
    // se deshace ANTES que nada — antes quedaba montado encima.
    // ─────────────────────────────────────────────────────────────────

    /// v17.7 · Cierra el panel abierto del bundle (Menú/sheet): el
    /// mismo camino del swipe-down (click en el backdrop) — sin tocar
    /// el historial. Asíncrono por naturaleza (el DOM decide).
    private fun cerrarPanelBrasas() {
        try {
            brasas.evaluateJavascript(
                "(function(){try{var bd=document.querySelector(" +
                    "'.z-50.absolute.inset-0,[class*=\"backdrop\"],[class*=\"overlay\"]');" +
                    "if(bd){bd.click();return true}return false}catch(x){return false}})()",
                null
            )
        } catch (_: Exception) {}
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        // 0 · v17.7 · EL MENÚ (o cualquier panel del bundle) CIERRA
        //    PRIMERO — pero la pregunta vive en el DOM: la respuesta
        //    (asíncrona, jamás bloqueando el hilo) decide. Panel
        //    abierto → se cierra y ATRÁS muere ahí; si no → el ATRÁS
        //    de siempre continúa íntegro.
        if (brasasCargada) {
            try {
                brasas.evaluateJavascript(
                    "(function(){try{var bd=document.querySelector(" +
                        "'.z-50.absolute.inset-0,[class*=\"backdrop\"],[class*=\"overlay\"]');" +
                        "return !!(bd&&bd.getBoundingClientRect().height>0)" +
                        "}catch(x){return false}})()"
                ) { res ->
                    if (res != null && res.trim() == "true") {
                        cerrarPanelBrasas()
                    } else {
                        deshacerNativo()
                    }
                }
                return
            } catch (_: Exception) {
                // Sin DOM vivo: el ATRÁS nativo de siempre.
            }
        }
        deshacerNativo()
    }

    /// El ATRÁS de siempre (el que ya vivía aquí): velos → vídeo →
    /// capa real → BRASAS decide → raíz = casa. v17.7 lo aísla para
    /// que el paso cero (panel) pueda llamarlo cuando el DOM dice
    /// que no hay panel abierto.
    private fun deshacerNativo() {
        // 1 · los velos primero.
        if (veloPuerta != null) { quitarVeloPuerta(); return }
        if (veloBloqueo != null) {
            try { raiz.removeView(veloBloqueo) } catch (_: Exception) {}
            veloBloqueo = null
            return
        }

        // 1.5 · el vídeo a pantalla completa.
        val video = videoView
        if (video != null) {
            try { raiz.removeView(video) } catch (_: Exception) {}
            try { videoCallback?.onCustomViewHidden() } catch (_: Exception) {}
            videoView = null
            videoCallback = null
            return
        }

        // 2 · LA CAPA REAL respira hacia atrás.
        val capa = capaReal
        if (capa != null && capa.parent != null) {
            val w = webReal
            if (w != null && w.canGoBack()) {
                // v16.2.0 · §5 (H1 Fase 3): ATRÁS re-consulta la puerta
                // con el destino REAL del historial — una enemiga ya
                // vista NO regresa porque su pase venciera. Si la puerta
                // niega, su velo/carta ya nació: no se navega.
                val hist = w.copyBackForwardList()
                val dest = hist.getItemAtIndex(hist.currentIndex - 1)?.url ?: ""
                if (dest.startsWith("http") && !laPuertaDejaPasar(dest)) return
                w.goBack(); return
            }
            cerrarCapaReal()
            return
        }

        // 3 · BRASAS decide: __brasasBack() → "back" = capa cerrada o
        //    historial retrocedido. "exit" = no hay nada que deshacer
        //    y el ATRÁS, COMO EN CUALQUIER APP, vuelve a la casa:
        //    finish() de la actividad. La raíz se abandona por ATRÁS
        //    (jamás a mitad de la navegación). Si el hook no existe
        //    (web vieja) o el JS no respira, igual: ATRÁS en la raíz
        //    sale del Navegante. v14.5 por mandato del Director.
        if (esperandoBack) return
        esperandoBack = true
        try {
            brasas.evaluateJavascript(
                "(window.__brasasBack ? window.__brasasBack() : 'exit')"
            ) { res ->
                esperandoBack = false
                val r = res?.trim('"') ?: "exit"
                if (r == "back") return@evaluateJavascript
                finish()
            }
        } catch (_: Exception) {
            esperandoBack = false
            // Sin JS vivo: ATRÁS en la raíz = salir, como en cualquier app.
            finish()
        }
    }

    // ─────────────────────────────────────────────────────────────────
    // LAS UTILIDADES DE A BORDO
    // ─────────────────────────────────────────────────────────────────
    // v15.18 · A7 · EL TOKEN DE BRASA — calco del .fl-token (r85.css):
    // radial ámbar, punto de luz, glow 3.4 s; hermano muerto marrón.

    fun dp(v: Float): Float =
        NavUi.dp(this, v)

    fun dp(v: Int): Int = dp(v.toFloat()).toInt()

    fun hostDe(url: String): String? = try {
        // v16.2.0 · §5 (H-07 Fase 3): canonización IDN/punycode del
        // host — los homógrafos unicode no esquivan la puerta.
        DomainRules.hostCanonico(Uri.parse(url).host) ?: Uri.parse(url).host
    } catch (_: Exception) {
        null
    }

    fun respuestaVacia(): WebResourceResponse =
        WebResourceResponse("text/plain", "utf-8", ByteArrayInputStream(ByteArray(0)))

    /** JSON-string mínimo sin librerías. */
    fun jsonDe(s: String): String {
        val sb = StringBuilder("\"")
        for (c in s) when (c) {
            '"' -> sb.append("\\\"")
            '\\' -> sb.append("\\\\")
            '\n' -> sb.append("\\n")
            '\r' -> sb.append("\\r")
            '\t' -> sb.append("\\t")
            else -> if (c < ' ') sb.append("\\u%04x".format(c.code)) else sb.append(c)
        }
        return sb.append('"').toString()
    }

    fun descargar(url: String, disposition: String?, mime: String?) {
        try {
            // v16.2.1 · F4.1 §3/§9 (defecto A-4): las descargas iban
            // DIRECTAS al DownloadManager sin puerta ni escudo — una
            // página permitida podía bajar contenido de un dominio
            // restringido por debajo de toda la ley. La puerta juzga
            // IGUAL que una navegación (con su carta si toca) y el
            // escudo corta al rastreador. La descarga no pasa si la
            // puerta la niega: el usuario ve la carta, no un archivo.
            val host = hostDe(url) ?: ""
            if (host.isNotEmpty() && host != "127.0.0.1" && host != "localhost") {
                if (Escudo.bloquea(this, prefs, host)) return
                if (!laPuertaDejaPasar(url)) return
            }
            val nombre = nombreDe(url, disposition)
            val r = DownloadManager.Request(Uri.parse(url))
            r.setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
            if (mime != null) r.setMimeType(mime)
            r.setDestinationInExternalPublicDir(
                Environment.DIRECTORY_DOWNLOADS, nombre)
            r.setAllowedOverMetered(true)
            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as? DownloadManager ?: return
            val id = dm.enqueue(r)
            NavegantePrefs.apuntarDescarga(prefs, id, nombre, url)
        } catch (_: Exception) {
            // permisos raros → el sistema decide
        }
    }

    fun nombreDe(url: String, disposition: String?): String {
        val deUrl = url.substringAfterLast('/').substringBefore('?')
        if (deUrl.contains('.') && deUrl.length > 3) {
            return try {
                java.net.URLDecoder.decode(deUrl, "UTF-8")
            } catch (_: Exception) { deUrl }
        }
        if (!disposition.isNullOrBlank()) {
            val m = Regex("filename\\*?=\"?([^\";]+)\"?").find(disposition)
            if (m != null) return m.groupValues[1]
        }
        return "descarga-" + System.currentTimeMillis()
    }

    // ─────────────────────────────────────────────────────────────────
    // LA PÁGINA DE DUELO (NO CARGÓ · REINTENTAR) — v14.2: el reintento
    // pide la URL viva al casco (fuego://reintentar), nunca un 404 mudo.
    // ─────────────────────────────────────────────────────────────────
    fun paginaDuelo(urlFallada: String, destino: String): String {
        val esBrasas = destino.contains("/brasas")
        val d = if (esBrasas) "fuego://reintentar" else destino
        val dSeguro = d.replace("&", "&amp;").replace("'", "&#39;")
            .replace("<", "&lt;").replace(">", "&gt;")
        return """
        <!DOCTYPE html><html lang="es"><head><meta charset="utf-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
          body{background:#050505;color:#ededed;font-family:sans-serif;
               display:flex;flex-direction:column;align-items:center;
               justify-content:center;height:100vh;margin:0;text-align:center}
          .k{letter-spacing:2.5px;color:#FFB53D;font-size:10px;font-weight:500}
          h1{font-size:34px;margin:10px 0 6px;font-weight:400}
          .u{color:#4a4a4a;font-size:11px;max-width:80%;overflow:hidden;
             text-overflow:ellipsis;white-space:nowrap}
          button{margin-top:26px;background:#ededed08;color:#8a8a8a;
                 border:1px solid #ededed24;border-radius:12px;
                 padding:13px 34px;letter-spacing:2.2px;font-size:10.5px}
        </style></head><body>
          <div class="k">FUEGO / NAVEGANTE</div>
          <h1>NO CARGÓ</h1>
          <button onclick="location.href='$dSeguro'">REINTENTAR</button>
        </body></html>
        """.trimIndent()
    }
}
