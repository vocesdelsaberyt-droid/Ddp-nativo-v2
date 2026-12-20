package com.fuego.launcher

// ─────────────────────────────────────────────────────────────────────────────
// FUEGO v11.0.0 — LAS VISTAS DEL CANON .85 DEL NAVEGANTE
//   · LA ROSA (qs2-astrolabe): respira 4,8 s · anillo 90 s · aguja 5,6 s
//   · LA ROSA-MINI (qs-needle-east 0,64 s) del handoff
//   · EL VELO DE BRASAS (qs2-veil)
//   · LA LLAMA INSIGNIA (la esquina del fuego de la casa, con su número)
//   · NAVUI — los botones del canon .85 (los mismos del bautismo):
//     fondo #ededed08, borde #ededed24, radio 12, Sora Medium mayúsculas.
// ─────────────────────────────────────────────────────────────────────────────

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.Shader
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.cos
import kotlin.math.sin

// ═════════════════════════════════════════════════════════════════════════════
// NAVUI — el canon .85 de botones y textos, PARA TODO EL NAVEGANTE.
// ═════════════════════════════════════════════════════════════════════════════
object NavUi {

    // ── tokens del canon .85 (los literales de la casa) ──
    const val cBg = 0xFF050505.toInt()
    const val cSurfaceAlt = 0xFF1A1A1A.toInt()
    const val cHairline = 0xFF1F1F1F.toInt()
    const val cInk = 0xFFEDEDED.toInt()
    const val cInk2 = 0xFF8A8A8A.toInt()
    const val cInk3 = 0xFF4A4A4A.toInt()
    const val cFog = 0xFF6E6E6E.toInt()
    const val cEmber = 0xFFFFB53D.toInt()
    const val cFlame = 0xFFFF8A1F.toInt()
    const val cRojo = 0xFFB54545.toInt()

    fun dp(context: Context, v: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, context.resources.displayMetrics)

    fun dp(context: Context, v: Int): Int = dp(context, v.toFloat()).toInt()

    /**
     * EL BOTÓN DEL CANON .85 — el mismo del bautismo de la casa:
     * fondo translúcido, borde hairline, radio 12, Sora Medium.
     * Variantes:
     *   primario → borde #ededed24 · tinta clara (ASÍ ES, EMPEZAR…)
     *   fuego    → borde brasa · texto brasa (la invitación a pagar)
     *   fantasma → sin borde · tinta apagada (la salida sin bulla)
     */
    fun boton(
        context: Context,
        texto: String,
        variante: String = "primario",
        sp: Float = 12f
    ): TextView {
        val (fondo, borde, tinta) = when (variante) {
            "fuego" -> Triple(
                0x14FF8A1F.toInt(), (0x66FF8A1F).toInt(), cEmber
            )
            "fantasma" -> Triple(Color.TRANSPARENT, Color.TRANSPARENT, cInk2)
            else -> Triple(0x08EDEDED.toInt(), 0x24EDEDED.toInt(), cInk)
        }
        return TextView(context).apply {
            this.text = texto
            textSize = sp
            setTextColor(tinta)
            letterSpacing = 0.14f
            typeface = FuegoBrand.soraMedium(context)
            gravity = Gravity.CENTER
            isClickable = true
            val pad = dp(context, 15f).toInt()
            setPadding(pad, dp(context, 13f).toInt(), pad, dp(context, 13f).toInt())
            background = GradientDrawable().apply {
                setColor(fondo)
                cornerRadius = dp(context, 12f)
                if (fondo != Color.TRANSPARENT || borde != Color.TRANSPARENT) {
                    if (borde != Color.TRANSPARENT) setStroke(1, borde)
                }
            }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT
            )
        }
    }

    /** La fila de menú de Brave, vestida de canon: glifo + texto. */
    fun filaMenu(
        context: Context,
        glifo: String,
        texto: String,
        alTocar: () -> Unit
    ): LinearLayout {
        val fila = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(
                dp(context, 6f).toInt(), dp(context, 14f).toInt(),
                dp(context, 6f).toInt(), dp(context, 14f).toInt()
            )
            isClickable = true
        }
        fila.addView(TextView(context).apply {
            this.text = glifo
            textSize = 15f
            setTextColor(cInk2)
            gravity = Gravity.CENTER
            layoutParams = LinearLayout.LayoutParams(
                dp(context, 30f).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT
            )
        })
        fila.addView(TextView(context).apply {
            this.text = texto
            textSize = 13.5f
            setTextColor(cInk)
            letterSpacing = 0.06f
            typeface = FuegoBrand.soraLight(context)
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        })
        fila.setOnClickListener {
            vibrar(context)
            alTocar()
        }
        return fila
    }

    /** v13 · LA FILA CON ICONO REAL — el menú sin texto-glífos. */
    fun filaMenuIcono(
        context: Context,
        glyph: Int,
        texto: String,
        alTocar: () -> Unit
    ): LinearLayout {
        val fila = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(
                dp(context, 10f).toInt(), dp(context, 13f).toInt(),
                dp(context, 10f).toInt(), dp(context, 13f).toInt()
            )
            isClickable = true
            background = android.graphics.drawable.RippleDrawable(
                android.content.res.ColorStateList.valueOf(0x0FFFFFFF),
                null, null)
        }
        fila.addView(icono(context, glyph, tamanoDp = 20, tinta = cInk2, padDp = 0).apply {
            layoutParams = LinearLayout.LayoutParams(
                dp(context, 34f).toInt(), dp(context, 34f).toInt()).apply {
                marginEnd = dp(context, 12f).toInt()
            }
        })
        fila.addView(TextView(context).apply {
            this.text = texto
            textSize = 13.5f
            setTextColor(cInk)
            letterSpacing = 0.06f
            typeface = FuegoBrand.soraLight(context)
            layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
        })
        fila.setOnClickListener {
            vibrar(context)
            alTocar()
        }
        return fila
    }

    /** El kicker (FUEGO / EL ESCUDO…) — la firma de la marca. */
    fun kicker(context: Context, texto: String): TextView =
        TextView(context).apply {
            this.text = texto
            textSize = 10f
            setTextColor(cEmber)
            letterSpacing = 0.28f
            typeface = FuegoBrand.soraMedium(context)
        }

    /** El título de fuego — Bebas. */
    fun titulo(context: Context, texto: String, sp: Float = 32f): TextView =
        TextView(context).apply {
            this.text = texto
            textSize = sp
            setTextColor(cInk)
            letterSpacing = 0.04f
            typeface = FuegoBrand.bebas(context)
        }

    /** El cuerpo — Sora Light, apagado. */
    fun cuerpo(context: Context, texto: String, sp: Float = 11f): TextView =
        TextView(context).apply {
            this.text = texto
            textSize = sp
            setTextColor(cInk2)
            setLineSpacing(dp(context, 3f), 1f)
            typeface = FuegoBrand.soraLight(context)
        }

    /** El número — JetBrains Mono. */
    fun mono(context: Context, texto: String, sp: Float = 13f, tinta: Int = cEmber): TextView =
        TextView(context).apply {
            this.text = texto
            textSize = sp
            setTextColor(tinta)
            typeface = FuegoBrand.mono(context)
        }

    /** El sello (PEAJE / BLOQUEADA / PRIVADA…) — la pastilla de la lista .85. */
    fun sello(context: Context, texto: String, tinta: Int = cEmber): TextView =
        TextView(context).apply {
            this.text = texto
            textSize = 7.5f
            setTextColor(tinta)
            letterSpacing = 0.2f
            typeface = FuegoBrand.soraMedium(context)
            setPadding(dp(context, 7f).toInt(), dp(context, 3f).toInt(), dp(context, 7f).toInt(), dp(context, 3f).toInt())
            background = GradientDrawable().apply {
                setColor(Color.TRANSPARENT)
                cornerRadius = dp(context, 7f)
                setStroke(1, (tinta and 0x00FFFFFF) or 0x33000000)
            }
        }

    /** Vibración sutil (la del bautismo). */
    fun vibrar(context: Context) {
        try {
            val vib: android.os.Vibrator =
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                    (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? android.os.VibratorManager)?.defaultVibrator ?: return
                } else {
                    @Suppress("DEPRECATION")
                    context.getSystemService(Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                        ?: return
                }
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                vib.vibrate(android.os.VibrationEffect.createOneShot(18, 40))
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(18)
            }
        } catch (_: Exception) {}
    }

    /** v12 · EL DOBLE TIC de la casa — cambiar de pestaña, la manada. */
    fun vibrarDoble(context: Context) {
        try {
            val vib: android.os.Vibrator =
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.S) {
                    (context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE)
                            as? android.os.VibratorManager)?.defaultVibrator ?: return
                } else {
                    @Suppress("DEPRECATION")
                    context.getSystemService(Context.VIBRATOR_SERVICE) as? android.os.Vibrator
                        ?: return
                }
            if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                vib.vibrate(android.os.VibrationEffect.createWaveform(
                    longArrayOf(0, 14, 70, 14), intArrayOf(0, 46, 0, 46), -1))
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(30)
            }
        } catch (_: Exception) {}
    }

    /** Etiqueta de una línea que se encoge (los títulos de tarjetas). */
    fun unaLinea(tv: TextView) {
        tv.maxLines = 1
        tv.ellipsize = TextUtils.TruncateAt.END
        tv.isSingleLine = true
    }

    // ═══ v13 · EL NAVEGANTE 5.0 · LA FÍSICA DE LA CASA ═══════════════
    // Resortes amortiguados reales (la curva que hace que Brave se
    // sienta caro) + hápticos del sistema + iconos con feedback vivo.

    /** Háptico premium: CONFIRM (los toggles y adopciones). */
    fun hapticoConfirmar(view: View) {
        try {
            if (android.os.Build.VERSION.SDK_INT >= 30) {
                view.performHapticFeedback(
                    android.view.HapticFeedbackConstants.CONFIRM)
            } else vibrar(view.context)
        } catch (_: Exception) {}
    }

    /** Háptico premium: CONTEXT_CLICK (tocar tarjeta, abrir hoja). */
    fun hapticoTocar(view: View) {
        try {
            if (android.os.Build.VERSION.SDK_INT >= 30) {
                view.performHapticFeedback(
                    android.view.HapticFeedbackConstants.CONTEXT_CLICK)
            } else vibrar(view.context)
        } catch (_: Exception) {}
    }

    /** Háptico premium: GESTURE_END (soltar un swipe, cerrar pestaña). */
    fun hapticoGesto(view: View) {
        try {
            if (android.os.Build.VERSION.SDK_INT >= 30) {
                view.performHapticFeedback(
                    android.view.HapticFeedbackConstants.GESTURE_END)
            } else vibrarDoble(view.context)
        } catch (_: Exception) {}
    }

    /**
     * v13 · LA FÁBRICA DE ICONOS — vector de la casa, teñido al vuelo,
     * touch target de 44dp (Brave usa 48; 44 con paddings respira más
     * en una barra de 54dp). [activo] enciende la brasa.
     */
    fun icono(
        context: Context, glyph: Int, tamanoDp: Int = 22,
        tinta: Int = cInk2, padDp: Int = 11
    ): android.widget.ImageView {
        return android.widget.ImageView(context).apply {
            setImageResource(glyph)
            imageTintList = android.content.res.ColorStateList.valueOf(tinta)
            layoutParams = LinearLayout.LayoutParams(
                dp(context, tamanoDp + padDp * 2),
                dp(context, tamanoDp + padDp * 2)
            ).apply { gravity = Gravity.CENTER_VERTICAL }
            scaleType = android.widget.ImageView.ScaleType.CENTER_INSIDE
            isClickable = true
            isFocusable = true
            foreground = null
            background = android.graphics.drawable.RippleDrawable(
                android.content.res.ColorStateList.valueOf(0x14FF8A1F.toInt()),
                null, null)
        }
    }

    /** Cambia la tinta de un icono (estado activo/en brasa). */
    fun teñir(iv: android.widget.ImageView, tinta: Int) {
        iv.imageTintList = android.content.res.ColorStateList.valueOf(tinta)
    }

    /**
     * v13 · EL PULSO VIVO — todo lo tocado respira: al tocar se
     * encoge (0.94) con curva de salida rápida, al soltar vuelve con
     * RESORTE (la micro-oscilación que se siente premium).
     */
    fun pulsoVivo(v: View, alTocar: (() -> Unit)? = null) {
        v.setOnTouchListener { view, ev ->
            when (ev.actionMasked) {
                android.view.MotionEvent.ACTION_DOWN -> {
                    view.animate().scaleX(0.92f).scaleY(0.92f)
                        .setDuration(90).setInterpolator(
                            android.view.animation.DecelerateInterpolator())
                        .start()
                    false
                }
                android.view.MotionEvent.ACTION_UP, android.view.MotionEvent.ACTION_CANCEL -> {
                    view.animate().scaleX(1f).scaleY(1f)
                        .setDuration(380).setInterpolator(InterpResorte(zeta = 0.62f))
                        .start()
                    if (ev.actionMasked == android.view.MotionEvent.ACTION_UP) {
                        alTocar?.invoke()
                    }
                    false
                }
                else -> false
            }
        }
    }

    /**
     * v13 · LA HOJA QUE RESPIRA — entrada/salida de hojas con resorte
     * amortiguado (zeta 0.92, rigidez 420: se asienta en ~330 ms,
     * un sobrepaso de 2-3% — el punto exacto de Brave/Arc).
     */
    fun hojaResorte(
        v: View, entrar: Boolean, altoPx: Int,
        alFin: (() -> Unit)? = null
    ) {
        val y0 = if (entrar) altoPx.toFloat() * 1.08f else v.translationY
        val y1 = if (entrar) 0f else altoPx.toFloat() * 1.12f
        if (entrar) {
            v.visibility = View.VISIBLE
            v.alpha = 1f
        }
        v.animate().translationY(y1)
            .setDuration(if (entrar) 360 else 280)
            .setInterpolator(
                if (entrar) InterpResorte(zeta = 0.9f, rigidez = 430f)
                else android.view.animation.AccelerateInterpolator(1.35f))
            .withEndAction {
                if (entrar) {
                    v.translationY = 0f
                } else {
                    v.visibility = View.GONE
                }
                alFin?.invoke()
            }
        if (entrar) v.translationY = y0
    }
}

// ═════════════════════════════════════════════════════════════════════════════
// EL INTERPOLADOR DE RESORTE — solución analítica del oscilador
// amortiguado (m=1): x(t) = 1 − e^(−ζωt)·(cos(ω_d t) + ζ/√(1−ζ²)·sin(ω_d t))
// ω = √rigidez · ω_d = ω·√(1−ζ²) — la MISMA curva que DynamicAnimation.
// ═════════════════════════════════════════════════════════════════════════════
class InterpResorte(
    private val zeta: Float = 0.9f,
    private val rigidez: Float = 420f
) : android.view.animation.Interpolator {

    private val w: Float = kotlin.math.sqrt(rigidez.toDouble()).toFloat()
    private val wd: Float =
        if (zeta >= 0.99f) w * 0.12f
        else w * kotlin.math.sqrt((1f - zeta * zeta).toDouble()).toFloat()

    override fun getInterpolation(t: Float): Float {
        if (t <= 0f) return 0f
        if (t >= 1f) return 1f
        val e = kotlin.math.exp((-zeta * w * t).toDouble()).toFloat()
        val c = kotlin.math.cos((wd * t).toDouble()).toFloat()
        val s = kotlin.math.sin((wd * t).toDouble()).toFloat()
        return (1f - e * (c + (zeta * w / wd) * s)).coerceAtMost(1.28f)
    }
}

// ═════════════════════════════════════════════════════════════════════════════
// LA ROSA — el astrolabio de la búsqueda (canon qs2 de la .85, intacto).
// ═════════════════════════════════════════════════════════════════════════════
// (RosaView vive en NaveganteRosas.kt — desduplicado r14)
