package com.fuego.launcher.ui.screens

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design
import com.fuego.launcher.ui.theme.designScale
import com.fuego.launcher.ui.theme.fuegoInsets
import com.fuego.launcher.ui.state.DrawerApp
import com.fuego.launcher.ui.state.FireCounterState
import com.fuego.launcher.ui.state.HomeUiEvent

/**
 * FUEGO · LA HOJA DE PASES NUEVA (v17.9.12 · el defecto ⑤ del Redmi).
 *
 * El defecto: tocar una fila con sello PASE en el cajón REAL abría la hoja
 * VIEJA del motor (la PassSelectionScreen del Dart) o una pantalla vacía.
 *
 * LA VERDAD: el web85 actual (r103 «EL PRECIO DE VERDAD» + r128 «EL CIERRE
 * DEL PASE», v17.7.2) abre SU hoja — aquí reconstruida NATIVA 1:1 sobre el
 * DOM medido con Playwright/Chromium @360×800 DPR3
 * (work-analysis/hoja_pases/passes_boxes.json + 51d033…r85.css + r103.css):
 *
 *   .pa-head ....... «PASES» Sora 600 · 11px · ls 2 + «· 5 AL DÍA» JBM
 *                    10,5 ink2 + LOS 5 TOKENS CIRCULARES (28px, gap 11)
 *                    a la derecha: vivos radiales de oro con su brillo,
 *                    gastados brasas apagadas con borde #ffb53d29
 *   .pa-app ........ «EL PASE» Sora 400 · 11 · ls 2 · ember · mt 16
 *   .pass-opt ×4 ... superficie · borde hairline · radius 14 · padding
 *                    17/20 · mt 12: «2 MIN» Sora 16 ink + la llama que se
 *                    paga (22×30) + «−2» JBM 11 ink2 (−5 · −12 · −20)
 *   .r103-oro ...... LA FILA DEL ORO «TU MEDIDA» · «de 1 a 30 min · al
 *                    precio justo de tu fuego» · PÍLDORA «PRÓXIMAMENTE»
 *                    JBM 6,5 · borde oro .36 · bg oro .05 · radius 13
 *   .passes-mirror . la frase de la casa · Sora 12 · italic · ink2 · mt 28
 *   .passes-cancel . «CANCELAR» Sora 11 · ls 2 · ink3 · mt 8 · pad 12
 *
 * LAS DOSIS VIVEN DE VERDAD: cada opción llama a la concesión TRANQUILA
 * del nativo (ConcesionTranquila.conceder — el bolsillo honesto, las
 * alarmas y la contabilidad diferida de la carta v6.9.13); la hoja muere
 * y la app nace. Nada de la lógica vieja r85: la casa es la v17.7.2.
 */
@Composable
fun HojaPases(
    app: DrawerApp,
    fire: FireCounterState,
    phrase: String,
    onEvent: (HomeUiEvent) -> Unit,
    modifier: Modifier = Modifier,
) {
    val s = designScale()
    val insets = fuegoInsets()
    val view = LocalView.current
    val haptic = LocalHapticFeedback.current

    // EL BOLSILLO DE VERDAD: 5 pases al día (passesTotal del canon), los
    // vivos = passesAvailable. Los gastados respiran apagados.
    val total = 5
    val vivos = fire.passesAvailable.coerceIn(0, total)

    // LA HOJA ENTERA: página opaca a sangre (el .passes del original), con
    // su aire interior del CSS: max(safe,10) + 24 arriba, 30 a los lados.
    Column(
        modifier = modifier
            .fillMaxSize()
            .background(FuegoColor.Bg)
            .testTag(FuegoTestTags.HOJA_PASES)
            .verticalScroll(rememberScrollState())
            .padding(
                top = maxOf(insets.top, (10f * s).dp) + (24f * s).dp,
                start = (30f * s).dp,
                end = (30f * s).dp,
                bottom = (8f * s).dp,
            ),
    ) {
        // ── .pa-head ────────────────────────────────────────────────────
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier.fillMaxWidth(),
        ) {
            Text(
                text = "PASES",
                style = TxPaKicker.design(s),
                color = FuegoColor.Ink,
            )
            Spacer(Modifier.width((8f * s).dp))
            Text(
                text = "· 5 AL DÍA",
                style = TxPaMono.copy(fontSize = 10.5.sp, letterSpacing = 1.5.sp).design(s),
                color = FuegoColor.Ink2,
            )
            Spacer(Modifier.weight(1f))
            repeat(total) { i ->
                val vivo = i < vivos
                if (i > 0) Spacer(Modifier.width((11f * s).dp))
                TokenPase(vivo = vivo, s = s)
            }
        }
        // El borde inferior del head (.pa-head border-bottom .5px #ededed33)
        // con su aire (padding-bottom 14px del CSS).
        Spacer(Modifier.height((14f * s).dp))
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(0.5.dp)
                .background(HairlinePases),
        )

        // ── .pa-app: «EL PASE» (r128: el nombre neutro honesto) ─────────
        Text(
            text = "EL PASE",
            style = TxPaApp.design(s),
            color = FuegoColor.Ember,
            modifier = Modifier.padding(top = (16f * s).dp, start = (2f * s).dp),
        )

        // ── LAS CUATRO DOSIS (.pass-opt ×4) ─────────────────────────────
        DosisPase(minutos = 2, coste = 2, s = s) {
            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
            onEvent(HomeUiEvent.GrantPass(app, 2))
        }
        DosisPase(minutos = 5, coste = 5, s = s) {
            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
            onEvent(HomeUiEvent.GrantPass(app, 5))
        }
        DosisPase(minutos = 10, coste = 12, s = s) {
            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
            onEvent(HomeUiEvent.GrantPass(app, 10))
        }
        DosisPase(minutos = 15, coste = 20, s = s) {
            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
            onEvent(HomeUiEvent.GrantPass(app, 15))
        }

        // ── .r103-oro: LA FILA DEL ORO — «TU MEDIDA» + «PRÓXIMAMENTE» ───
        Row(
            verticalAlignment = Alignment.CenterVertically,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = (12f * s).dp)
                .clip(RoundedCornerShape((13f * s).dp))
                .background(Gold.copy(alpha = 0.05f))
                .border(0.5.dp, Gold.copy(alpha = 0.36f), RoundedCornerShape((13f * s).dp))
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                ) {
                    // La medida propia aún no respira (la píldora lo dice):
                    // la casa honesta no inventa una puerta que no existe.
                    view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                }
                .padding(horizontal = (13f * s).dp, vertical = (12f * s).dp),
        ) {
            Canvas(modifier = Modifier.size((16.5f * s).dp)) { drawOroMedalla(this) }
            Spacer(Modifier.width((11f * s).dp))
            Column(Modifier.weight(1f)) {
                Text(
                    text = "TU MEDIDA",
                    style = TxOroTitle.design(s),
                    color = FuegoColor.Pearl,
                )
                Spacer(Modifier.height((2.5f * s).dp))
                Text(
                    text = "de 1 a 30 min · al precio justo de tu fuego",
                    style = TxOroSub.design(s),
                    color = FuegoColor.Ink2,
                    maxLines = 1,
                )
            }
            Spacer(Modifier.width((11f * s).dp))
            // .r103-oro-pill: «PRÓXIMAMENTE» JBM 6,5 · borde oro .42
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(99.dp))
                    .background(Gold.copy(alpha = 0.13f))
                    .border(0.5.dp, Gold.copy(alpha = 0.42f), RoundedCornerShape(99.dp))
                    .padding(horizontal = (7f * s).dp, vertical = (3.5f * s).dp),
            ) {
                Text(
                    text = "PRÓXIMAMENTE",
                    style = TxPill.design(s),
                    color = Gold,
                )
            }
            Spacer(Modifier.width((9f * s).dp))
            Text(
                text = "›",
                style = TextStyle(fontFamily = FuegoType.Sora, fontWeight = FontWeight.W300, fontSize = 16.sp).design(s),
                color = Gold.copy(alpha = 0.75f),
            )
        }

        // ── .passes-mirror: LA FRASE DE LA CASA ─────────────────────────
        Text(
            text = phrase.ifBlank { "NO APAGARÉ MI FUEGO INTERIOR" },
            style = TxMirror.design(s),
            color = FuegoColor.Ink2,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = (28f * s).dp),
        )

        // ── .passes-cancel ──────────────────────────────────────────────
        Text(
            text = "CANCELAR",
            style = TxCancel.design(s),
            color = FuegoColor.Ink3,
            textAlign = TextAlign.Center,
            modifier = Modifier
                .fillMaxWidth()
                .padding(top = (8f * s).dp)
                .clip(RoundedCornerShape((12f * s).dp))
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                ) {
                    view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                    onEvent(HomeUiEvent.ClosePassesSheet)
                }
                .padding(vertical = (12f * s).dp),
        )
    }
}

/** .pass-opt: UNA DOSIS — superficie, hairline, radius 14, padding 17/20. */
@Composable
private fun DosisPase(
    minutos: Int,
    coste: Int,
    s: Float,
    onDosis: () -> Unit,
) {
    val view = LocalView.current
    Row(
        verticalAlignment = Alignment.CenterVertically,
        modifier = Modifier
            .fillMaxWidth()
            .padding(top = (12f * s).dp)
            .clip(RoundedCornerShape((14f * s).dp))
            .background(FuegoColor.Surface)
            .border(0.5.dp, FuegoColor.Hairline, RoundedCornerShape((14f * s).dp))
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
            ) { onDosis() }
            .padding(horizontal = (20f * s).dp, vertical = (17f * s).dp)
            .testTag(FuegoTestTags.HOJA_PASES_DOSIS),
    ) {
        Text(
            text = "$minutos MIN",
            style = TxMins.design(s),
            color = FuegoColor.Ink,
        )
        Spacer(Modifier.weight(1f))
        // .cur: la llama que se paga (fl-vida 22×30) + el precio «−N» JBM 11.
        Canvas(modifier = Modifier.size(width = (20f * s).dp, height = (27.5f * s).dp)) {
            drawLlamaCoste(this)
        }
        Spacer(Modifier.width((5f * s).dp))
        Text(
            text = "−$coste",
            style = TxCost.design(s),
            color = FuegoColor.Ink2,
        )
    }
}

/** .pa-token: 28px — el vivo (oro radial + brillo) y el gastado (brasa). */
@Composable
private fun TokenPase(vivo: Boolean, s: Float) {
    Box(
        modifier = Modifier
            .size((28f * s).dp)
            .testTag(
                if (vivo) FuegoTestTags.HOJA_PASES_TOKEN_VIVO
                else FuegoTestTags.HOJA_PASES_TOKEN_GASTADO
            ),
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            if (vivo) {
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xFFFFE0A3), Color(0xFFFFB53D), Color(0xFFC97F16)),
                        center = Offset(size.width * 0.38f, size.height * 0.30f),
                        radius = size.width * 0.75f,
                    ),
                    radius = size.minDimension / 2f,
                )
                // el brillo blanco (.pa-token.live:after) arriba-izquierda
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xE6FFF8E6), Color(0x00FFF8E6)),
                        center = Offset(size.width * 0.32f, size.height * 0.24f),
                        radius = size.width * 0.24f,
                    ),
                    radius = size.width * 0.18f,
                )
            } else {
                drawCircle(
                    brush = Brush.radialGradient(
                        colors = listOf(Color(0xFF4A3315), Color(0xFF2E1F0C), Color(0xFF191106)),
                        center = Offset(size.width * 0.40f, size.height * 0.32f),
                        radius = size.width * 0.75f,
                    ),
                    radius = size.minDimension / 2f,
                )
                drawCircle(
                    color = Color(0xFFFFB53D29),
                    radius = size.minDimension / 2f,
                )
            }
        }
    }
}

/** La llama del coste (.fl-vida 22×30 de r103): el goteo de la casa. */
private fun drawLlamaCoste(scope: DrawScope) {
    val w = scope.size.width
    val h = scope.size.height
    // la lágrima de la llama (el óvalo embebido del canvas del original)
    scope.drawOval(
        brush = Brush.radialGradient(
            colors = listOf(Color(0xFFFF8A1F), Color(0xFFC24E00)),
            center = Offset(w * 0.5f, h * 0.38f),
            radius = w * 0.55f,
        ),
        topLeft = Offset(w * 0.08f, h * 0.04f),
        size = Size(w * 0.84f, h * 0.62f),
    )
    // el núcleo claro
    scope.drawOval(
        brush = Brush.radialGradient(
            colors = listOf(Color(0xFFFFE0A3), Color(0xFFFFB53D00)),
            center = Offset(w * 0.5f, h * 0.40f),
            radius = w * 0.30f,
        ),
        topLeft = Offset(w * 0.28f, h * 0.22f),
        size = Size(w * 0.44f, h * 0.34f),
    )
    // la vela bajo la llama (el foso de la casa)
    scope.drawRoundRect(
        color = Color(0xFF3A2A12),
        topLeft = Offset(w * 0.30f, h * 0.86f),
        size = Size(w * 0.40f, h * 0.10f),
        cornerRadius = CornerRadius(w * 0.06f, w * 0.06f),
    )
}

/** La medalla de oro de TU MEDIDA (.r103-oro-med 16,5). */
private fun drawOroMedalla(scope: DrawScope) {
    val w = scope.size.width
    val h = scope.size.height
    scope.drawCircle(
        brush = Brush.radialGradient(
            colors = listOf(Color(0xFFFFE9B8), Gold, Color(0xFFD9A62E)),
            center = Offset(w * 0.5f, h * 0.42f),
            radius = w * 0.6f,
        ),
        radius = w * 0.5f,
    )
    scope.drawCircle(
        color = Color(0x66D9A62E),
        radius = w * 0.28f,
        center = Offset(w * 0.5f, h * 0.5f),
    )
}

// ── Los estilos de la hoja (px CSS del web85, .design(s) los viste) ──────
/** .pa-head .t: Sora 600 · 11px · ls 2. */
private val TxPaKicker = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.SemiBold,
    fontSize = 11.sp,
    letterSpacing = 2.sp,
)

/** .pa-head .pa-rule base: JBM 400 (la talla la viste la llamada). */
private val TxPaMono = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = 10.5.sp,
)

/** .pa-app: Sora 400 · 11 · ls 2. */
private val TxPaApp = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.W400,
    fontSize = 11.sp,
    letterSpacing = 2.sp,
)

/** .pass-opt .mins: Sora 400 · 16 · ls −0,1. */
private val TxMins = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.W400,
    fontSize = 16.sp,
    letterSpacing = (-0.1f).sp,
)

/** .pass-opt .cur span: JBM 400 · 11. */
private val TxCost = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = 11.sp,
)

/** .r103-oro-tx .t: Sora 600 · 11,5 · ls 1,6. */
private val TxOroTitle = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.SemiBold,
    fontSize = 11.5.sp,
    letterSpacing = 1.6.sp,
)

/** .r103-oro-tx .s: JBM 400 · 7 · ls 0,8. */
private val TxOroSub = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = 7.sp,
    letterSpacing = 0.8.sp,
)

/** .r103-oro-pill: JBM 400 · 6,5 · ls 1,1. */
private val TxPill = TextStyle(
    fontFamily = FuegoType.JetBrainsMono,
    fontWeight = FontWeight.W400,
    fontSize = 6.5.sp,
    letterSpacing = 1.1.sp,
)

/** .passes-mirror: Sora 400 · 12 · italic. */
private val TxMirror = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.W400,
    fontSize = 12.sp,
    fontStyle = FontStyle.Italic,
)

/** .passes-cancel: Sora 400 · 11 · ls 2. */
private val TxCancel = TextStyle(
    fontFamily = FuegoType.Sora,
    fontWeight = FontWeight.W400,
    fontSize = 11.sp,
    letterSpacing = 2.sp,
)

// ── Los colores propios de la hoja (r103.css / r85.css verbatim) ─────────
/** var(--gold) del canon: el oro del precio de verdad. */
private val Gold = Color(0xFFFFD166)

/** .pa-head border-bottom: #ededed33. */
private val HairlinePases = Color(0x1FEDEDED)
