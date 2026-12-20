package com.fuego.launcher.ui.components

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.requiredWidth
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.ColorMatrix
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.imageResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.fuego.launcher.R
import com.fuego.launcher.ui.screens.FuegoTestTags
import com.fuego.launcher.ui.screens.HomeMetrics
import com.fuego.launcher.ui.state.AnchorState
import com.fuego.launcher.ui.theme.FuegoColor
import com.fuego.launcher.ui.theme.FuegoMotion
import com.fuego.launcher.ui.theme.FuegoType
import com.fuego.launcher.ui.theme.design

/**
 * FUEGO · El ancla de la casa (verdad del DOM web85 a 360×800).
 *
 *  - `.home-anchor`: la foto llena el aire elástico; `.anchor-outer` mide
 *    330,7 × 291,47 (margin 0 −8·s a cada lado del wrap) y NUNCA cambia de
 *    tamaño con la frase: el hueco de la frase (68,41) está reservado en
 *    reposo y en revelado. La foto no se encoge ni la frase la pisa.
 *  - LA FRASE (.anchor-phrase, r87): ESTÁTICA BAJO LA FOTO — jamás un velo
 *    encima de la fotografía. Bebas 24·s / lh 27,36·s / ls 1·s / --pearl /
 *    uppercase; padding-top 20·s y las dos líneas (o la una) centradas en el
 *    hueco. Tocarla abre el editor del original (visual_anchor.dart).
 *  - LA FOTO: grayscale(100%), ContentScale.Crop centrado (la 3:4 vertical
 *    del león se recorta centrada, como mide el original).
 *  - EL ANILLO: 0,5dp de --hairline y la sombra de la casa
 *    (0 22px 48px −20px #00000099) pintada a mano.
 *
 * LEÓN POR DEFECTO (orden del Director): sin foto de galería, el marco
 * viste el bitmap real de la casa — assets/web85/img/anchor.png (LA NUBE).
 */
@Composable
fun AnchorPhoto(
    anchor: AnchorState,
    revealed: Boolean,
    s: Float,
    modifier: Modifier = Modifier,
    onLongPress: (() -> Unit)? = null,
    onEditPhrase: (() -> Unit)? = null,
) {
    val revealAlpha by animateFloatAsState(
        targetValue = if (revealed) 1f else 0f,
        animationSpec = tween(
            durationMillis = FuegoMotion.DUR_REVEAL,
            easing = FuegoMotion.Standard,
        ),
        label = "anchor-reveal",
    )
    val phraseStyle = FuegoType.AnchorPhrase.design(HomeMetrics.homeTextScale(s))
    val radius = (HomeMetrics.PHOTO_RADIUS * s).dp
    val shape = RoundedCornerShape(radius)

    Column(
        modifier = modifier
            .fillMaxSize()
            .then(
                if (onLongPress != null) {
                    Modifier.pointerInput(Unit) {
                        detectTapGestures(onLongPress = { onLongPress() })
                    }
                } else {
                    Modifier
                },
            ),
    ) {
        // ── El marco de la foto: alto elástico menos el hueco de la frase ──
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .weight(1f),
            contentAlignment = Alignment.Center,
        ) {
            Box(
                modifier = Modifier
                    .requiredWidth((HomeMetrics.PHOTO_W * s).dp)
                    .fillMaxHeight()
                    .testTag(FuegoTestTags.HOME_ANCHOR_PHOTO)
                    // LA SOMBRA DE LA CASA (r81): 0 22px 48px −20px #00000099
                    .drawBehind {
                        drawIntoCanvas { canvas ->
                            val blurPx = (24f * s).dp.toPx()
                            val paint = android.graphics.Paint(
                                android.graphics.Paint.ANTI_ALIAS_FLAG,
                            ).apply {
                                color = 0x99000000.toInt()
                                maskFilter = android.graphics.BlurMaskFilter(
                                    blurPx,
                                    android.graphics.BlurMaskFilter.Blur.NORMAL,
                                )
                            }
                            val insetPx = (20f * s).dp.toPx()
                            val offsetY = (22f * s).dp.toPx()
                            canvas.nativeCanvas.drawRoundRect(
                                insetPx, insetPx + offsetY,
                                size.width - insetPx, size.height - insetPx + offsetY,
                                radius.toPx(), radius.toPx(), paint,
                            )
                        }
                    }
                    .clip(shape)
                    .background(FuegoColor.SurfaceAlt)
                    .border(0.5.dp, FuegoColor.Hairline, shape),
            ) {
                val defaultPhoto: ImageBitmap = ImageBitmap.imageResource(R.drawable.fuego_anchor_leon)
                val customPhoto: ImageBitmap? = remember(anchor.photoPath) {
                    decodeAnchorPhoto(anchor.photoPath)?.asImageBitmap()
                }
                Image(
                    bitmap = customPhoto ?: defaultPhoto,
                    contentDescription = null,
                    contentScale = ContentScale.Crop,
                    alignment = Alignment.Center,
                    colorFilter = remember { grayscaleFilter() },
                    modifier = Modifier.fillMaxSize(),
                )

                // La racha (.anchor-streak): a 9px del borde inferior de la
                // foto, ley v14.38 — nace APAGADA, solo AJUSTES la enciende.
                if (anchor.showStreak) {
                    Text(
                        text = streakText(anchor.streakDays),
                        style = FuegoType.AnchorStreak.design(HomeMetrics.homeTextScale(s)),
                        color = FuegoColor.Ink2,
                        modifier = Modifier
                            .align(Alignment.BottomCenter)
                            .fillMaxWidth()
                            .padding(bottom = (9f * s).dp)
                            .alpha(revealAlpha),
                    )
                }
            }
        }

        // ── LA FRASE ANCLA: bloque PROPIO debajo de la foto (el hueco de
        // 68,41dp reservado SIEMPRE — frase corta de 1 línea y larga de 2
        // centradas en él, jamás sobre la fotografía).
        val phraseAlpha = if (anchor.showPhrase) 1f else revealAlpha
        // El hueco EXTERNO mide 68,41dp y es el que el banco y el UIAutomator
        // miden (la caja con padding reduce la caja de semántica al contenido).
        // El testTag vive en la caja exterior; el padding, en la interior.
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height((HomeMetrics.PHRASE_H * s).dp)
                .testTag(FuegoTestTags.HOME_ANCHOR_PHRASE),
        ) {
            Box(
                contentAlignment = Alignment.Center,
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(
                        top = (HomeMetrics.PHRASE_PAD_TOP * s).dp,
                        start = (HomeMetrics.PHRASE_PAD_SIDE * s).dp,
                        end = (HomeMetrics.PHRASE_PAD_SIDE * s).dp,
                    )
                    .then(
                        if (onEditPhrase != null && (revealed || anchor.showPhrase)) {
                            Modifier.pointerInput(anchor.phrase) {
                                detectTapGestures(onTap = { onEditPhrase() })
                            }
                        } else {
                            Modifier
                        },
                    ),
            ) {
                Text(
                    text = anchor.phrase.uppercase(),
                    style = phraseStyle,
                    color = FuegoColor.Pearl,
                    textAlign = TextAlign.Center,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier
                        .fillMaxWidth()
                        .alpha(phraseAlpha),
                )
            }
        }
    }
}

/**
 * FASE 3: la foto del usuario (fuego_photo_path de la bóveda Dart) se
 * decodifica UNA sola vez por composición (remember por ruta). Ruta
 * vacía o ilegible → null → el león de la casa (la ley del original:
 * sin foto, el marco viste anchor.png, jamás un stock impuesto).
 */
private fun decodeAnchorPhoto(path: String): android.graphics.Bitmap? {
    if (path.isBlank()) return null
    return runCatching {
        val f = java.io.File(path)
        if (!f.exists() || !f.canRead()) return null
        android.graphics.BitmapFactory.decodeFile(f.absolutePath)
    }.getOrNull()
}

/** La casa habla: "N dias de consistencia" (verbatim de __telar.js). */
private fun streakText(days: Int): String =
    if (days == 1) "1 día de consistencia" else "$days días de consistencia"

/** grayscale(100%) tal cual el original: ColorMatrix(saturation = 0f). */
private fun grayscaleFilter(): ColorFilter =
    ColorFilter.colorMatrix(ColorMatrix().apply { setToSaturation(0f) })
