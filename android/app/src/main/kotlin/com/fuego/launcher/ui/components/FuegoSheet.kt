package com.fuego.launcher.ui.components

import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.unit.dp
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoShape
import com.fuego.launcher.ui.theme.LocalFuegoMotion
import com.fuego.launcher.ui.theme.motionDuration

/**
 * FUEGO · La hoja modal reutilizable (Tabla 12 #15 y §3.5 de la auditoría).
 *
 * La casa no usa dialogos del sistema: todas las superficies superpuestas
 * son hojas inferiores. El velo es un SCRIM DEGRADADO OPACO sobre la
 * familia de #0F0F0FF2 (la sustitucion del blur de 22px que garantiza
 * 120Hz estables: Modifier.blur es API 31+ y consume mas de la mitad del
 * presupuesto de 8,3ms por fotograma en un SoC de gama media). La tarjeta
 * viste el degradado 160deg de la ceremonia (rgba(24,20,14,.92) a
 * rgba(14,12,8,.94)) con borde de 1px de ambar al 20 por ciento y radio
 * superior de 18. Entrada 0,5s curva estandar, salida 0,32s, con el velo
 * tapando el tabbar (aqui por orden de composicion: la hoja se dibuja
 * despues).
 */
@Composable
fun FuegoSheet(
    visible: Boolean,
    onDismiss: () -> Unit,
    modifier: Modifier = Modifier,
    content: @Composable ColumnScope.() -> Unit,
) {
    val motion = LocalFuegoMotion.current
    val inDuration = motionDuration(FuegoMotion.DUR_SHEET_IN, motion)
    val outDuration = motionDuration(FuegoMotion.DUR_SHEET_OUT, motion)
    val specIn = tween<Float>(durationMillis = inDuration, easing = FuegoMotion.Standard)
    val specOut = tween<Float>(durationMillis = outDuration, easing = FuegoMotion.Standard)

    if (visible) {
        BackHandler(onBack = onDismiss)
    }

    Box(modifier = modifier.fillMaxSize()) {
        // El velo: scrim degradado opaco (sin blur, 120Hz garantizados).
        AnimatedVisibility(
            visible = visible,
            enter = fadeIn(specIn),
            exit = fadeOut(specOut),
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(
                        brush = Brush.verticalGradient(
                            colorStops = arrayOf(
                                0f to FuegoColor.Veil.copy(alpha = 0.90f),
                                0.55f to FuegoColor.Veil,
                                1f to FuegoColor.Veil.copy(alpha = 0.97f),
                            ),
                        ),
                    )
                    .clickable(
                        interactionSource = remember { MutableInteractionSource() },
                        indication = null,
                        onClick = onDismiss,
                    ),
            )
        }

        // La tarjeta: fondo 160deg, borde ambar 20 por ciento, radio 18 arriba.
        AnimatedVisibility(
            visible = visible,
            enter = slideInVertically(
                animationSpec = tween(
                    durationMillis = inDuration,
                    easing = FuegoMotion.Standard,
                ),
            ) { it } + fadeIn(specIn),
            exit = slideOutVertically(
                animationSpec = tween(
                    durationMillis = outDuration,
                    easing = FuegoMotion.Standard,
                ),
            ) { it } + fadeOut(specOut),
            modifier = Modifier.align(Alignment.BottomCenter),
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(
                        brush = Brush.verticalGradient(
                            colors = listOf(FuegoColor.SheetTop, FuegoColor.SheetBottom),
                        ),
                        shape = FuegoShape.SheetTop,
                    )
                    .border(
                        width = 1.dp,
                        color = FuegoColor.SheetBorder,
                        shape = FuegoShape.SheetTop,
                    )
                    .padding(horizontal = 24.dp, vertical = 20.dp),
            ) {
                content()
            }
        }
    }
}
