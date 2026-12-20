package com.fuego.launcher.ui.theme

import androidx.compose.runtime.Composable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.TextUnitType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.unit.Dp

/**
 * FUEGO · LA LEY DE ESCALA DE DISEÑO (FASE 3 · B1).
 *
 * El original web85 es un lienzo de 393 px de ancho que el arranque
 * del index.html ESCALA a cualquier móvil: `s = innerWidth / 393`
 * (la variable --fp-s, replicada por r80/r86 en cada ley de la casa).
 * En el móvil del Director (360 dp): s = 0,916 — cada valor del CSS
 * vive multiplicado por s; en un 412 dp: s = 1,048.
 *
 * Compose traduce la MISMA matemática: cada px de diseño se viste
 * como (px · s).dp y cada tamaño tipográfico como (px · s).sp. Los
 * insets del sistema NUNCA escalan (son físicos), exactamente como
 * el f-screen del original los respira en px CSS reales.
 *
 * La lectura del ancho es UNA configuración (LocalConfiguration):
 * cero subcomposición por frame, cero BoxWithConstraints — la regla
 * §4.3.3 de la casa vive.
 */
val LocalDesignScale = staticCompositionLocalOf { 1f }

/** El ancho del lienzo de diseño del original (px CSS del f-screen). */
const val DESIGN_WIDTH = 393f

/** La escala viva: anchoDp / 393 (la ley --fp-s del index.html). */
@Composable
fun designScale(): Float = LocalDesignScale.current

/** px de diseño → Dp físicos ( multiplicado por la escala). */
fun Float.designDp(s: Float): Dp = (this * s).dp

/** px de diseño → sp (multiplicado por la escala; fontScale coerce aparte). */
fun Float.designSp(s: Float): TextUnit = (this * s).sp

/**
 * Viste un TextStyle con la escala: fontSize y los valores FIJOS en sp
 * (lineHeight, letterSpacing absolutos) escalan; los ratios en em
 * escalan solos con el fontSize (la misma ley del CSS: 1,5em es 1,5em).
 */
fun TextStyle.design(s: Float): TextStyle {
    if (s == 1f) return this
    fun TextUnit?.scaled(): TextUnit? = this?.takeIf { it != TextUnit.Unspecified }?.let {
        if (it.type == TextUnitType.Sp) (it.value * s).sp else it
    }
    return copy(
        fontSize = fontSize.takeIf { it != TextUnit.Unspecified }
            ?.let { if (it.type == TextUnitType.Sp) (it.value * s).sp else it }
            ?: fontSize,
        lineHeight = lineHeight.scaled() ?: lineHeight,
        letterSpacing = letterSpacing.scaled() ?: letterSpacing,
    )
}
