package com.fuego.launcher.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp

/**
 * FUEGO · Tema raíz de la UI nativa (Tabla 12 #5 de la auditoría).
 *
 * CompositionLocal de movimiento (la escala de animación del sistema) más
 * un MaterialTheme de envoltura SIN componentes M3 en la Homescreen: la
 * casa no usa diálogos ni controles del sistema, solo superficies propias.
 * MaterialTheme queda sembrado para que las hojas y futuras pantallas
 * hereden la paleta y la tipografía correctas si algún componente M3
 * aterriza en las siguientes fases.
 */
object FuegoTypography {
    val App = Typography(
        displayLarge = FuegoType.AnchorPhrase,
        titleLarge = FuegoType.AnchorPhrase,
        titleMedium = FuegoType.FireNumber,
        bodyLarge = FuegoType.Body,
        bodyMedium = FuegoType.Body,
        bodySmall = FuegoType.AnchorStreak,
        labelLarge = FuegoType.DockLabel,
        labelMedium = FuegoType.TabLabel,
        labelSmall = FuegoType.ActionChip,
    )
}

/** Tema de la casa: fondo, tinta y acentos exactos de la Tabla 6. */
@Composable
fun FuegoTheme(content: @Composable () -> Unit) {
    val motion = rememberFuegoMotion()
    CompositionLocalProvider(LocalFuegoMotion provides motion) {
        MaterialTheme(
            colorScheme = darkColorScheme(
                background = FuegoColor.Bg,
                onBackground = FuegoColor.Ink,
                surface = FuegoColor.Surface,
                onSurface = FuegoColor.Ink,
                surfaceVariant = FuegoColor.SurfaceAlt,
                onSurfaceVariant = FuegoColor.Ink2,
                outline = FuegoColor.Hairline,
                primary = FuegoColor.Ember,
                onPrimary = FuegoColor.Bg,
                secondary = FuegoColor.Pearl,
                onSecondary = FuegoColor.Bg,
                tertiary = FuegoColor.Gold,
                error = FuegoColor.Rescalo,
                onError = FuegoColor.Bg,
            ),
            typography = FuegoTypography.App,
            content = content,
        )
    }
}

/** Estilo de refuerzo para títulos de hoja (Bebas, tracking de casa). */
val FuegoSheetTitle: TextStyle
    get() = FuegoType.AnchorPhrase.copy(
        fontWeight = FontWeight.W400,
        fontSize = 20.sp,
        lineHeight = 22.sp,
        letterSpacing = (2f / 20f).em,
    )
