package com.fuego.launcher.ui.components

import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.layout
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.state.ClockState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design
import kotlin.math.floor

/**
 * v17.9.12 · LA CAJA EXACTA (defecto ① del Redmi): un layout modifier que
 * mide el contenido natural y REPORTA la altura EXACTA del DOM — el
 * interior respira, pero el nodo (sus bounds, lo que uiautomator y el
 * banco de paridad miden) mide `heightPx`. La métrica de fuente del
 * cristal (MIUI, Robolectric, Roboto W200) jamás vuelve a empujar la
 * fecha contra la divisoria: la caja es LA del web85, ni un px más.
 *
 * Comportamiento CSS equivalente: `.home-clock { height: 78,19px }` con
 * los glifos desbordando (overflow visible) — el texto grande sangra su
 * caja, el layout no lo sabe.
 */
internal fun Modifier.cajaExactaPx(heightPx: Int): Modifier = layout { measurable, constraints ->
    val p = measurable.measure(
        androidx.compose.ui.unit.Constraints(
            minWidth = 0,
            maxWidth = constraints.maxWidth,
            minHeight = 0,
            maxHeight = androidx.compose.ui.unit.Constraints.Infinity,
        ),
    )
    layout(p.width, heightPx) { p.placeRelative(0, 0) }
}

/**
 * FUEGO · El reloj y la fecha de la casa (verdad del DOM web85 a 360×800).
 *
 *  - `.home-clock`: 88px CSS × 0,916 = 80,6sp · W200 · lh 78,2dp · ls −2,29.
 *  - `.home-date`: 14px CSS × 0,916 = 12,83sp · W300 · lh 16,92dp · ls 0,34
 *    (la ley eJ: nace en 22 y SE AUTO-ENCOGE a la columna del reloj; aquí
 *    la talla ya está medida y solo se encoge si la fecha no cabe).
 *
 * La fecha se pinta en MAYÚSCULAS (text-transform de r81) y la columna mide
 * el ancho del RELOJ (180,4dp): la fecha no estira la columna.
 *
 * v17.9.11 · LA ESCALA: cada valor del DOM viaja multiplicado por `s`; la
 * fuente del reloj viste `FuegoType.Clock.design(s)`.
 * v17.9.12 · LA CAJA EXACTA: el reloj reporta 78,19·s y la fecha 16,92·s
 * (DATE_TOP_DOM 124,83 → bottom 141,75, aire de 7,34dp sobre la divisoria
 * — el defecto ① del Redmi: la caja del reloj crecía con su métrica de
 * fuente y empujaba la fecha contra la línea).
 */
@Composable
fun HomeClock(
    clock: ClockState,
    onOpenClock: () -> Unit,
    s: Float,
    modifier: Modifier = Modifier,
) {
    val measurer = rememberTextMeasurer()
    val clockStyle = FuegoType.Clock.design(HomeMetrics.homeTextScale(s))
    val dateStyle = homeDateStyle(s)

    // El ancho de la columna es el ancho del RELOJ (la casa no se estira con
    // la fecha: se auto-encoge a su sombra, la ley eJ).
    val clockWidthPx = remember(clock.hourMinute, s) {
        if (clock.hourMinute.isEmpty()) 0
        else measurer.measure(AnnotatedString(clock.hourMinute), clockStyle).size.width
    }
    val dateSkin = remember(clock.date) { clock.date.uppercase() }
    // v17.9.12 · LAS CAJAS EXACTAS DEL DOM (px de la casa):
    val density = LocalDensity.current
    val clockBoxH = with(density) { (HomeMetrics.CLOCK_LH * s).dp.roundToPx() }
    val dateBoxH = with(density) { (HomeMetrics.DATE_LH * s).dp.roundToPx() }
    // La fecha medida a su talla DOM; si no cabe en la columna, se encoge
    // (piso 8sp — la fecha jamás invade la llama).
    val fittedDate = remember(dateSkin, clockWidthPx, s) {
        if (clockWidthPx <= 0 || dateSkin.isEmpty()) {
            dateStyle
        } else {
            val measured = measurer.measure(AnnotatedString(dateSkin), dateStyle)
            val w = measured.size.width
            if (w in 1..clockWidthPx) {
                dateStyle
            } else {
                val base = HomeMetrics.DATE_FONT * s
                val size = maxOf(8f * s, floor(clockWidthPx.toFloat() / w * base))
                dateStyle.copy(fontSize = size.sp, lineHeight = (HomeMetrics.DATE_LH * s).sp)
            }
        }
    }

    Column(
        modifier = modifier.clickable(
            interactionSource = remember { MutableInteractionSource() },
            indication = null,
            onClick = onOpenClock,
        ),
    ) {
        Text(
            text = clock.hourMinute,
            style = clockStyle,
            color = FuegoColor.Ink,
            maxLines = 1,
            overflow = TextOverflow.Clip,
            // LA CAJA EXACTA del DOM: 78,19·s de alto — la métrica viva de
            // la fuente ya no decide (el defecto ① del Redmi).
            // v17.9.12-r9 · EL TAG DE LA CAJA: el banco mide ESTE nodo (el
            // párrafo interior de Robolectric miente con 35px).
            // v17.9.13 · LA TINTA SUBE 9dp: Compose clama la caja de línea al
            // ascent de la fuente cuando el line-height (0,97em) es menor que
            // la caja de la fuente; el Chromium del web85 centra la caja en el
            // line-height y la tinta nace 9dp arriba. Medido en el emulador:
            // la tinta nativa caía en 114,67dp y la del web85 en 105,67dp. La
            // caja exacta se queda (el banco la mide); la tinta viaja a su
            // sitio del DOM.
            modifier = Modifier
                .testTag(FuegoTestTags.HOME_CLOCK_TIME)
                .cajaExactaPx(clockBoxH)
                .graphicsLayer { translationY = -(CLOCK_INK_SHIFT * s).dp.toPx() },
        )
        // v17.9.12-r4 · EL AIRE DEL DOM VIVE FUERA DEL NODO: el padding-top
        // (7,33·s) rodea la caja de la fecha SIN entrar en sus bounds — el
        // nodo de semántica mide EXACTAMENTE la caja del DOM (124,83..
        // 141,75) y el aire a la divisoria vuelve a ser 7,34dp, lo que el
        // uiautomator del Redmi y el banco de paridad miden.
        Box(modifier = Modifier.padding(top = (HomeMetrics.DATE_PAD_TOP * s).dp)) {
            Text(
                text = dateSkin,
                style = fittedDate,
                color = FuegoColor.Ink2,
                maxLines = 1,
                overflow = TextOverflow.Clip,
                // La fecha respira en su caja DOM: 16,92·s (bottom 141,75
                // — 7,34dp de aire sobre la divisoria).
                modifier = Modifier
                    .testTag(FuegoTestTags.HOME_DATE)
                    .cajaExactaPx(dateBoxH)
                    // la fecha respira 0,9dp más abajo (su mitad de leading
                    // del CSS; la tinta del DOM nace en 129,33, no en 128,67)
                    .graphicsLayer { translationY = (DATE_INK_SHIFT * s).dp.toPx() },
            )
        }
    }
}

/** La tinta del reloj sube 9dp sobre su caja (la ley del Chromium). */
private const val CLOCK_INK_SHIFT = 9f

/** La tinta de la fecha baja 0,9dp (su mitad de leading). */
private const val DATE_INK_SHIFT = 0.9f

/** La fecha de la casa: W300 · 14px CSS (×s) · ls 0,37px (×s) · lh 1,32em.
 *  v17.9.13 · viste el Roboto clásico de [FuegoType.Date] (la fuente del DOM),
 *  con su mitad de leading centrada — la misma tinta del web85. */
private fun homeDateStyle(s: Float): TextStyle = FuegoType.Date.copy(
    fontSize = (HomeMetrics.DATE_FONT * s).sp,
    lineHeight = (HomeMetrics.DATE_LH * s).sp,
    letterSpacing = (HomeMetrics.DATE_LS * s).sp,
)
