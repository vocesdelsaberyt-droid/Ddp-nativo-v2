// lib NaveganteRosas.kt — v15.19.3+
// ═══════════════════════════════════════════════════════════════════
// §3C · LA BRÚJULA DE BÚSQUEDA, RECUPERADA — código VERBATIM de la
// v15.7.0 del Director (NaveganteVistas.kt:548-602, «canon qs2 de la
// .85, intacto»): la rosa-mini del handoff, la aguja virando al ESTE
// en 0,64 s. Es la animación que aparecía AL REALIZAR LA BÚSQUEDA —
// distinta de la cinemática de la llama (esa sigue retirada, §E).
// La rosa grande (astrolabio: respira 4,8 s · anillo 90 s · aguja
// 5,6 s) viaja también, por si la casa quiere respirarla entera.
// ═══════════════════════════════════════════════════════════════════
package com.fuego.launcher

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Shader
import android.graphics.RadialGradient
import android.view.View
import kotlin.math.cos
import kotlin.math.sin

/** La rosa-mini del handoff (86 px) — la aguja vira al ESTE (0,64 s). */
class RosaMiniView(context: Context, tamanoPx: Float) : View(context) {

    private val pCirculo = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#1F1F1F"); style = Paint.Style.STROKE; strokeWidth = 1f
    }
    private val pMarca = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#3E3E3E"); style = Paint.Style.STROKE; strokeWidth = 1f
    }
    private val pAguja = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#ffb53d"); style = Paint.Style.FILL
    }
    private val pViento = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#6e6e6e")
        textSize = 7f * context.resources.displayMetrics.density
        textAlign = Paint.Align.CENTER
        typeface = FuegoBrand.mono(context)
    }
    private val nace = System.nanoTime()
    private val viraje = android.animation.ValueAnimator.ofFloat(0f, 90f).apply {
        duration = 640
        startDelay = 80
        interpolator = android.view.animation.DecelerateInterpolator()
        start()
    }

    override fun onDraw(c: Canvas) {
        val w = width.toFloat()
        val cx = w / 2f
        val R = w * 0.46f
        c.drawCircle(cx, cx, R, pCirculo)
        for (i in 0 until 24) {
            val ang = Math.toRadians((i * 15f).toDouble())
            val cosr = cos(ang.toFloat())
            val sinr = sin(ang.toFloat())
            c.drawLine(
                cx + cosr * R, cx + sinr * R,
                cx + cosr * (R - w * 0.03f), cx + sinr * (R - w * 0.03f), pMarca
            )
        }
        val a = if (viraje.isRunning) (viraje.animatedValue as? Float ?: 90f) else 90f
        c.save()
        c.rotate(a, cx, cx)
        c.drawPath(Path().apply {
            moveTo(cx, cx - R * 0.55f)
            lineTo(cx + w * 0.03f, cx)
            lineTo(cx, cx + R * 0.18f)
            lineTo(cx - w * 0.03f, cx)
            close()
        }, pAguja)
        c.restore()
        c.drawText("N", cx, cx - R * 0.72f + pViento.textSize * 0.35f, pViento)
        if (System.nanoTime() - nace < 1_400_000_000L) postInvalidateOnAnimation()
    }
}

/** LA ROSA — el astrolabio de la búsqueda (canon qs2 de la .85, intacto). */
class RosaView(context: Context, tamanoDp: Float) : View(context) {

    private val pCirculo = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#1F1F1F"); style = Paint.Style.STROKE; strokeWidth = 1f
    }
    private val pMarca = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE; strokeWidth = 1f
    }
    private val pMarcaFuerte = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#8A8A8A"); style = Paint.Style.STROKE; strokeWidth = 1.2f
    }
    private val pViento = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#6e6e6e")
        textSize = 8.5f * resources.displayMetrics.density
        textAlign = Paint.Align.CENTER
        typeface = FuegoBrand.mono(context)
    }
    private val pVientoN = Paint(pViento).apply { color = Color.parseColor("#ffb53d") }
    private val pAguja = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#ffb53d"); style = Paint.Style.FILL
    }
    private val pBrasa = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }

    private var t0 = System.nanoTime()
    private var brasa: Shader? = null

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        val r = w / 2f
        brasa = RadialGradient(
            r, r, r,
            Color.parseColor("#ff8a1f21"), Color.TRANSPARENT, Shader.TileMode.CLAMP
        )
    }

    override fun onDraw(c: Canvas) {
        val w = width.toFloat()
        val cx = w / 2f
        val cy = w / 2f
        val R = w * 0.48f

        // La brasa que respira (4,8 s).
        val t = (System.nanoTime() - t0) / 1_000_000_000f
        val respira = 1f + 0.02f * (0.5f - 0.5f * cos((t / 4.8f) * 2f * Math.PI.toFloat()))

        pBrasa.shader = brasa
        c.drawCircle(cx, cy, R * respira * 1.35f, pBrasa)

        c.save()
        c.scale(respira, respira, cx, cy)
        c.drawCircle(cx, cy, R, pCirculo)

        // Las marcas (72 — cada 5°; cardinales encendidas), girando 90 s.
        val giro = (t / 90f) * 2f * Math.PI.toFloat()
        c.save()
        c.rotate(Math.toDegrees(giro.toDouble()).toFloat(), cx, cy)
        for (i in 0 until 72) {
            val ang = i * 5f
            val fuerte = i % 18 == 0
            val largo = if (fuerte) R * 0.07f else R * 0.035f
            val rad = Math.toRadians(ang.toDouble())
            val cosr = cos(rad.toFloat())
            val sinr = sin(rad.toFloat())
            pMarca.color = if (fuerte) Color.parseColor("#8A8A8A") else Color.parseColor("#3E3E3E")
            c.drawLine(
                cx + cosr * R, cy + sinr * R,
                cx + cosr * (R - largo), cy + sinr * (R - largo),
                if (fuerte) pMarcaFuerte else pMarca
            )
        }
        c.restore()

        // La aguja tambaleándose (5,6 s) — el norte que duda.
        val tambaleo = Math.toRadians(
            (7.0 * sin((t / 5.6f) * 2f * Math.PI.toFloat()).toDouble())
        )
        c.save()
        c.rotate(Math.toDegrees(tambaleo).toFloat(), cx, cy)
        val al = R * 0.62f
        val aw = R * 0.055f
        c.drawPath(Path().apply {
            moveTo(cx, cy - al)
            lineTo(cx + aw, cy)
            lineTo(cx, cy + al * 0.28f)
            lineTo(cx - aw, cy)
            close()
        }, pAguja)
        c.restore()

        c.drawCircle(cx, cy, w * 0.015f, pAguja)

        // Los vientos (con la N girando con las marcas).
        val dN = R * 0.82f
        c.save()
        c.rotate(Math.toDegrees(giro.toDouble()).toFloat(), cx, cy)
        c.drawText("N", cx, cy - dN + visto(), pVientoN)
        c.drawText("E", cx + dN, cy + visto() / 2, pViento)
        c.drawText("S", cx, cy + dN, pViento)
        c.drawText("O", cx - dN, cy + visto() / 2, pViento)
        c.restore()

        c.restore()
        // v12 · EL ALIENTO A 30 CUADROS: un ciclo de 4,8 s no necesita
        // 60 — la misma piel, la mitad del trabajo.
        postInvalidateOnAnimation()
    }

    private fun visto(): Float = pViento.textSize * 0.35f
}


// ═════════════════════════════════════════════════════════════════════════════
// VELO DE BRASAS · recuperado VERBATIM de la v15.7.0 (NaveganteVistas.kt:605-640)
// — el velo radial del canon qs2 que acompañaba la RosaView original.
// ═════════════════════════════════════════════════════════════════════════════
class VeloBrasa(context: Context, tamanoDp: Float) : View(context) {

    private val pBrasa = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = Color.parseColor("#FF8A1F"); style = Paint.Style.FILL
    }
    private val pVineta = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        shader = android.graphics.RadialGradient(
            tamanoDp * 0.5f, tamanoDp * 0.5f, tamanoDp * 0.55f,
            intArrayOf(Color.TRANSPARENT, Color.parseColor("#CC050505"), Color.parseColor("#F2050505")),
            floatArrayOf(0f, 0.72f, 1f), android.graphics.Shader.TileMode.CLAMP
        )
    }
    private val nace = System.nanoTime()
    private val azar = java.util.Random(7)

    override fun onDraw(c: Canvas) {
        val w = width.toFloat(); val h = height.toFloat(); val R = Math.min(w, h) * 0.5f
        val t = (System.nanoTime() - nace) / 1_000_000_000.0
        // brasas radiales: norte 13% / sur 11% del canon, parpadeo lento
        for (i in 0 until 7) {
            val ang = (azar.nextDouble() * Math.PI * 2).toFloat()
            val rad = R * (0.22f + 0.5f * azar.nextFloat())
            val alpha = (0.30f + 0.70f * (0.5 - 0.5 * Math.cos(t * 2.2 + i))).toFloat().coerceIn(0f, 1f)
            pBrasa.alpha = (alpha * 140).toInt()
            c.drawCircle(w / 2 + rad * kotlin.math.cos(ang), h / 2 + rad * kotlin.math.sin(ang), 1.6f * resources.displayMetrics.density, pBrasa)
        }
        c.drawCircle(w / 2, h / 2, R, pVineta)
        if (System.nanoTime() - nace < 1_400_000_000L) postInvalidateOnAnimation()
    }
}
