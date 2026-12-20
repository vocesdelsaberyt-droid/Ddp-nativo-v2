package com.fuego.launcher.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import android.view.HapticFeedbackConstants
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.state.DockAction
import com.fuego.launcher.ui.state.DockItem
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design
import kotlinx.collections.immutable.ImmutableList

/**
 * FUEGO · El dock inferior (verdad del DOM web85 a 360×800).
 *
 * `.home-dock26`: 48px CSS × s de alto (43,97 visual), margin 0 −24 (a
 * sangre de lado a lado del cristal), padding 0 18·s, space-between. Las
 * etiquetas a 9,5·s / 400 · ls 2,47·s viven en --ink al 45 %; en presión
 * suben al 90 y destellan con dock-flash-in (0,2s, scale .94 a 1) en
 * --ember con text-shadow 0 0 12px #FF8A1F66, con su colchón de
 * 16·s 10·s por puerta. La piel de letras es la .26 de la casa:
 * TELÉFONO · AJUSTES · CÁMARA.
 */
@Composable
fun HomeDock(
    dock: ImmutableList<DockItem>,
    onAction: (DockAction) -> Unit,
    s: Float,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier
            .fillMaxWidth()
            .height((HomeMetrics.DOCK_H * s).dp)
            .padding(horizontal = (HomeMetrics.DOCK_PAD_H * s).dp),
        horizontalArrangement = Arrangement.SpaceBetween,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        dock.forEach { item ->
            DockDoor(
                item = item,
                onAction = onAction,
                s = s,
            )
        }
    }
}

@Composable
private fun DockDoor(
    item: DockItem,
    onAction: (DockAction) -> Unit,
    s: Float,
) {
    val view = LocalView.current
    val density = LocalDensity.current
    val interaction = remember { MutableInteractionSource() }
    val pressed by interaction.collectIsPressedAsState()

    // dock-flash-in: 0,2s de scale .94 a 1 con la curva estándar de la casa.
    val scale by animateFloatAsState(
        targetValue = if (pressed) 0.94f else 1f,
        animationSpec = tween(
            durationMillis = FuegoMotion.DUR_DOCK_FLASH,
            easing = FuegoMotion.Standard,
        ),
        label = "dock-flash-in",
    )
    // :active opacidad .9 sobre el .45 de reposo (medido); .flash viste ámbar con glow.
    val alpha = if (pressed) 0.9f else 0.45f
    val labelColor = if (pressed) FuegoColor.Ember else FuegoColor.Ink

    Text(
        text = item.label,
        style = FuegoType.DockLabel.design(HomeMetrics.homeTextScale(s)).copy(
            shadow = if (pressed) {
                // text-shadow 0 0 12px #FF8A1F66 en px físicos: Shadow pide
                // Float (blurRadius), no Dp (misma ley que el offset).
                with(density) {
                    Shadow(color = FuegoColor.DockFlashGlow, blurRadius = (12f * s).dp.toPx())
                }
            } else {
                null
            },
        ),
        color = labelColor.copy(alpha = alpha),
        maxLines = 1,
        modifier = Modifier
            .graphicsLayer {
                scaleX = scale
                scaleY = scale
            }
            .clickable(
                interactionSource = interaction,
                indication = null,
            ) {
                view.performHapticFeedback(HapticFeedbackConstants.CONTEXT_CLICK)
                onAction(item.action)
            }
            .padding(
                horizontal = (HomeMetrics.DOCK_LABEL_PAD_H * s).dp,
                vertical = (HomeMetrics.DOCK_LABEL_PAD_V * s).dp,
            ),
    )
}
