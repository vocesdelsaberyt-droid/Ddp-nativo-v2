// android/app/src/main/kotlin/com/fuego/launcher/FuegoBrand.kt
// ─────────────────────────────────────────────────────────────────
// FUEGO v4.6.0 — SISTEMA DE DISEÑO NATIVO DE LA MARCA.
//
// ORDEN DEL DIRECTOR (§19.1, pulidos S3): «la fuente no se repite, la
// marca no se queda» — las pantallas nativas (LockoutActivity, los
// overlays del guardián) usaban Typeface.DEFAULT y no se reconocía la
// app. Este objeto trae la IDENTIDAD de DOPAMINE DETOX PHONE a todo lo
// que pinta Kotlin:
//
//   · Tipografías de marca cargadas de flutter_assets (las MISMAS que
//     usa Flutter: Sora para cuerpo, Bebas Neue para títulos de fuego,
//     JetBrains Mono para números) con fallback silencioso a la fuente
//     del sistema si la carga fallase (nunca crashea el guardián).
//   · La paleta DDP oficial (idéntica a DdpColors en Dart):
//       bg #0B0B0B · fg #EDEDED · muted #8A8A8A · deep #4A4A4A
//       fire #FF8A1F · fireBright #FFB53D · ember #E0421B
//   · Fábricas de TextView/Button con el estilo canónico: kickers con
//     tracking ancho y acento fuego, títulos Bebas, cuerpo Sora Light,
//     botones con borde fino (nada de botones grises por defecto).
//
// Arquitectura: un objeto (singleton) con caché de Typefaces — cargar
// un TTF cuesta ~5-15 ms; con caché se paga UNA vez por proceso.

package com.fuego.launcher

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.util.TypedValue
import android.view.Gravity
import android.widget.Button
import android.widget.TextView

object FuegoBrand {

    // ─── Paleta DDP (fuente única de verdad nativa) ────────────────
    const val BG = 0xFF0B0B0B.toInt()          // casi negro, casi descanso
    const val FG = 0xFFEDEDED.toInt()          // texto principal
    const val MUTED = 0xFF8A8A8A.toInt()       // texto secundario
    const val DEEP = 0xFF4A4A4A.toInt()        // detalles apagados
    const val FIRE = 0xFFFF8A1F.toInt()        // naranja fuego
    const val FIRE_BRIGHT = 0xFFFFB53D.toInt() // brasa clara
    const val EMBER = 0xFFE0421B.toInt()       // brasa roja
    const val CARD = 0xFF0F0F0F.toInt()        // tarjetas
    const val CARD2 = 0xFF131313.toInt()       // tarjetas 2
    const val BORDER = 0xFF1F1F1F.toInt()      // bordes hairline

    // ─── Caché de tipografías ──────────────────────────────────────
    @Volatile private var bebasCache: Typeface? = null
    @Volatile private var soraLightCache: Typeface? = null
    @Volatile private var soraRegularCache: Typeface? = null
    @Volatile private var soraMediumCache: Typeface? = null
    @Volatile private var monoCache: Typeface? = null

    /** Carga un TTF del bundle de Flutter con fallback silencioso. */
    private fun load(context: Context, assetPath: String): Typeface? {
        return try {
            Typeface.createFromAsset(context.assets, assetPath)
        } catch (e: Exception) {
            null
        }
    }

    /// Bebas Neue — los títulos de FUEGO (el grito, no la conversación).
    fun bebas(context: Context): Typeface =
        bebasCache ?: load(context, "flutter_assets/assets/fonts/BebasNeue-Regular.ttf")
            ?.also { bebasCache = it }
            ?: Typeface.DEFAULT_BOLD

    /// Sora Light — el cuerpo (la voz calmada de la marca).
    fun soraLight(context: Context): Typeface =
        soraLightCache ?: load(context, "flutter_assets/assets/fonts/Sora-Light.ttf")
            ?.also { soraLightCache = it }
            ?: Typeface.DEFAULT

    /// Sora Regular — cuerpo con un punto más de peso.
    fun soraRegular(context: Context): Typeface =
        soraRegularCache ?: load(context, "flutter_assets/assets/fonts/Sora-Regular.ttf")
            ?.also { soraRegularCache = it }
            ?: Typeface.DEFAULT

    /// Sora Medium — CTAs y etiquetas de botones.
    fun soraMedium(context: Context): Typeface =
        soraMediumCache ?: load(context, "flutter_assets/assets/fonts/Sora-Medium.ttf")
            ?.also { soraMediumCache = it }
            ?: Typeface.DEFAULT_BOLD

    /// JetBrains Mono — números y contadores.
    fun mono(context: Context): Typeface =
        monoCache ?: load(context, "flutter_assets/assets/fonts/JetBrainsMono-Regular.ttf")
            ?.also { monoCache = it }
            ?: Typeface.MONOSPACE

    // ─── Fábricas de texto canónicas ───────────────────────────────

    /// Kicker superior (EL PEAJE · LA PUERTA…) — Sora Medium 10sp,
    /// tracking +0.30, acento fuego. La firma de la marca.
    fun kicker(context: Context, text: String): TextView {
        return TextView(context).apply {
            this.text = text
            setTextColor(FIRE_BRIGHT)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10f)
            typeface = soraMedium(context)
            letterSpacing = 0.30f
            gravity = Gravity.CENTER
        }
    }

    /// Título de fuego — Bebas Neue, grande, blanco roto.
    fun fireTitle(context: Context, text: String, sizeSp: Float = 34f): TextView {
        return TextView(context).apply {
            this.text = text
            setTextColor(FG)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            typeface = bebas(context)
            gravity = Gravity.CENTER
            letterSpacing = 0.06f
        }
    }

    /// Cuerpo — Sora Light, gris muted.
    fun body(context: Context, text: String, sizeSp: Float = 12f): TextView {
        return TextView(context).apply {
            this.text = text
            setTextColor(MUTED)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            typeface = soraLight(context)
            gravity = Gravity.CENTER
            setLineSpacing(dp(context, 3f), 1.0f)
        }
    }

    /// Frase del usuario (Su Palabra) — Sora Light itálica en brasa.
    /// (v4.6.0: era SERIF itálica del sistema — bonita pero ajena; la
    /// marca dice Sora, y SUS palabras merecen la voz de su app.)
    fun userPhrase(context: Context, text: String): TextView {
        return TextView(context).apply {
            this.text = text
            setTextColor(FIRE_BRIGHT)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.create(soraLight(context), Typeface.ITALIC)
            gravity = Gravity.CENTER
            letterSpacing = 0.05f
        }
    }

    /// Número mono (contadores, precios) — JetBrains Mono.
    fun monoNumber(context: Context, text: String, sizeSp: Float = 13f): TextView {
        return TextView(context).apply {
            this.text = text
            setTextColor(DEEP)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            typeface = mono(context)
            gravity = Gravity.CENTER
        }
    }

    // ─── Fábricas de botones canónicas ─────────────────────────────

    /**
     * Botón de marca — fondo oscuro, borde hairline, texto Sora Medium.
     * variantes:
     *   primary → borde/txt claros (la acción por defecto)
     *   fire    → borde/txt fuego  (la invitación a pagar el peaje)
     *   ghost   → transparente     (la salida gratuita, sin bulla)
     */
    fun button(
        context: Context,
        label: String,
        variant: String = "primary",
        sizeSp: Float = 12.5f
    ): Button {
        val (border, txtColor) = when (variant) {
            "fire" -> FIRE to FIRE_BRIGHT
            "ghost" -> Color.TRANSPARENT to MUTED
            else -> 0xFF3A3A3A.toInt() to FG
        }
        return Button(context).apply {
            text = label
            setTextColor(txtColor)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, sizeSp)
            typeface = soraMedium(context)
            letterSpacing = 0.10f
            isAllCaps = false
            stateListAnimator = null // nada de elevación Material: somos plano
            background = GradientDrawable().apply {
                setColor(CARD2)
                cornerRadius = dp(context, 3f)
                if (border != Color.TRANSPARENT) setStroke(dp(context, 1f).toInt(), border)
            }
            setPadding(dp(context, 26f).toInt(), dp(context, 17f).toInt(), dp(context, 26f).toInt(), dp(context, 17f).toInt())
        }
    }

    /// Utilidades ───────────────────────────────────────────────────
    fun dp(context: Context, v: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, context.resources.displayMetrics)
}
