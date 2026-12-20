package com.fuego.launcher.ui.components

import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.unit.dp

/**
 * FUEGO · LOS GLIFOS DEL CRISTAL (FASE 3) — los iconos de UI del cajón
 * (buscar · volver · cerrar · chips de la hoja) EXTRAÍDOS del Material
 * Symbols Outlined que sirve el propio web85 (fonts/
 * MaterialSymbolsOutlined.woff2): contornos VERBATIM de la fuente,
 * trasladados a la retícula 24×24 (unidades de fuente ÷ 40, eje Y
 * volteado — la transformación canónica de Material). Nada dibujado a
 * mano: los bytes del path son los del glifo original.
 */
@Immutable
internal object FuegoChrome {

    internal val Paths: Map<String, String> = mapOf(
        "ArrowBackIosNew" to "M16.0 22.0 6.0 12.0 16.0 2.0 17.78 3.77 9.55 12.0 17.78 20.23Z",
        "Search" to "M19.6 21.0 13.3 14.7Q12.55 15.30 11.58 15.65Q10.60 16.0 9.5 16.0Q6.78 16.0 4.89 14.11Q3.0 12.22 3.0 9.5Q3.0 6.77 4.89 4.89Q6.78 3.0 9.5 3.0Q12.23 3.0 14.11 4.89Q16.0 6.77 16.0 9.5Q16.0 10.6 15.65 11.57Q15.3 12.55 14.70 13.30L21.0 19.6ZM9.5 14.0Q11.38 14.0 12.69 12.69Q14.0 11.38 14.0 9.5Q14.0 7.62 12.69 6.31Q11.38 5.0 9.5 5.0Q7.62 5.0 6.31 6.31Q5.0 7.62 5.0 9.5Q5.0 11.38 6.31 12.69Q7.62 14.0 9.5 14.0Z",
        "Close" to "M6.4 19.0 5.0 17.6 10.60 12.0 5.0 6.40 6.4 5.0 12.0 10.6 17.6 5.0 19.0 6.40 13.4 12.0 19.0 17.6 17.6 19.0 12.0 13.40Z",
        "Info" to "M11.0 17.0H13.0V11.0H11.0ZM13.0 8.0Q13.0 7.57 12.71 7.29Q12.43 7.0 12.0 7.0Q11.58 7.0 11.29 7.29Q11.0 7.57 11.0 8.0Q11.0 8.42 11.29 8.71Q11.58 9.0 12.0 9.0Q12.43 9.0 12.71 8.71Q13.0 8.42 13.0 8.0ZM12.0 22.0Q9.93 22.0 8.10 21.21Q6.28 20.43 4.93 19.08Q3.58 17.73 2.79 15.9Q2.0 14.07 2.0 12.0Q2.0 9.92 2.79 8.10Q3.58 6.27 4.93 4.92Q6.28 3.57 8.10 2.79Q9.93 2.0 12.0 2.0Q14.08 2.0 15.90 2.79Q17.73 3.57 19.08 4.92Q20.43 6.27 21.21 8.10Q22.0 9.92 22.0 12.0Q22.0 14.07 21.21 15.9Q20.43 17.73 19.08 19.08Q17.73 20.43 15.90 21.21Q14.08 22.0 12.0 22.0ZM12.0 20.0Q15.35 20.0 17.68 17.68Q20.0 15.35 20.0 12.0Q20.0 8.65 17.68 6.32Q15.35 4.0 12.0 4.0Q8.65 4.0 6.33 6.32Q4.0 8.65 4.0 12.0Q4.0 15.35 6.33 17.68Q8.65 20.0 12.0 20.0ZM12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Z",
        "Delete" to "M7.0 21.0Q6.18 21.0 5.59 20.41Q5.0 19.82 5.0 19.0V6.0H4.0V4.0H9.0V3.0H15.0V4.0H20.0V6.0H19.0V19.0Q19.0 19.82 18.41 20.41Q17.82 21.0 17.0 21.0ZM17.0 6.0H7.0V19.0Q7.0 19.0 7.0 19.0Q7.0 19.0 7.0 19.0H17.0Q17.0 19.0 17.0 19.0Q17.0 19.0 17.0 19.0ZM9.0 17.0H11.0V8.0H9.0ZM13.0 17.0H15.0V8.0H13.0ZM7.0 6.0V19.0Q7.0 19.0 7.0 19.0Q7.0 19.0 7.0 19.0Q7.0 19.0 7.0 19.0Q7.0 19.0 7.0 19.0Z",
        "Edit" to "M5.0 19.0H6.43L16.2 9.22L14.78 7.80L5.0 17.57ZM3.0 21.0V16.75L16.2 3.57Q16.5 3.30 16.86 3.15Q17.23 3.0 17.62 3.0Q18.03 3.0 18.40 3.15Q18.78 3.30 19.05 3.60L20.43 5.0Q20.73 5.27 20.86 5.65Q21.0 6.02 21.0 6.40Q21.0 6.80 20.86 7.16Q20.73 7.52 20.43 7.82L7.25 21.0ZM19.0 6.40 17.6 5.0ZM15.48 8.52 14.78 7.80 16.2 9.22Z",
        "PushPin" to "M16.0 12.0 18.0 14.0V16.0H13.0V22.0L12.0 23.0L11.0 22.0V16.0H6.0V14.0L8.0 12.0V5.0H7.0V3.0H17.0V5.0H16.0ZM8.85 14.0H15.15L14.0 12.85V5.0H10.0V12.85ZM12.0 14.0Z",
        "Block" to "M2.0 12.0Q2.0 9.92 2.79 8.10Q3.58 6.27 4.93 4.92Q6.28 3.57 8.10 2.79Q9.93 2.0 12.0 2.0Q14.08 2.0 15.90 2.79Q17.73 3.57 19.08 4.92Q20.43 6.27 21.21 8.10Q22.0 9.92 22.0 12.0Q22.0 14.07 21.21 15.9Q20.43 17.73 19.08 19.08Q17.73 20.43 15.90 21.21Q14.08 22.0 12.0 22.0Q9.93 22.0 8.10 21.21Q6.28 20.43 4.93 19.08Q3.58 17.73 2.79 15.9Q2.0 14.07 2.0 12.0ZM12.0 20.0Q13.35 20.0 14.60 19.56Q15.85 19.12 16.90 18.3L5.7 7.10Q4.88 8.15 4.44 9.40Q4.0 10.65 4.0 12.0Q4.0 15.35 6.33 17.68Q8.65 20.0 12.0 20.0ZM18.3 16.9Q19.12 15.85 19.56 14.6Q20.0 13.35 20.0 12.0Q20.0 8.65 17.68 6.32Q15.35 4.0 12.0 4.0Q10.65 4.0 9.4 4.44Q8.15 4.88 7.10 5.70ZM12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Q12.0 12.0 12.0 12.0Z",
    )

    // v17.9.5 · CI-FIX · LA BÓVEDA CONCURRENTE (igual que FuegoGlyphLaw:
    // el @Synchronized global ahogaba la UI durante el pre-forje).
    private val cache = java.util.concurrent.ConcurrentHashMap<String, ImageVector>(16)

    /** El ImageVector de un glifo de cristal (RELLENO, como la fuente). */
    fun glyph(name: String): ImageVector {
        cache[name]?.let { return it }
        return cache.computeIfAbsent(name) { n ->
            val d = Paths[n] ?: Paths.getValue("Close")
            ImageVector.Builder(
                name = "ms." + n,
                defaultWidth = 24.dp,
                defaultHeight = 24.dp,
                viewportWidth = 24f,
                viewportHeight = 24f,
            ).apply {
                addPath(
                    // v17.9.3 · CORRECCIÓN KOTLIN: addPath pide List<PathNode>
                    // (toNodes), NO un Path de dibujo (toPath).
                    PathParser().parsePathString(d).toNodes(),
                    fill = SolidColor(Color.White),
                    strokeLineCap = StrokeCap.Round,
                    strokeLineJoin = StrokeJoin.Round,
                )
            }.build()
        }
    }
}
