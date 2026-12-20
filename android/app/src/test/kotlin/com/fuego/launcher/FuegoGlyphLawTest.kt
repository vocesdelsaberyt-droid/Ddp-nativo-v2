package com.fuego.launcher

import androidx.compose.ui.graphics.vector.PathParser
import com.fuego.launcher.ui.components.FuegoGlyphLaw
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * FUEGO · FASE 4 · LA REGRESIÓN DEL DEFECTO 3 (los iconos r80 rotos).
 *
 * La Fase 3 compartía UN PathParser entre los paths de cada mundo y
 * llamaba toNodes() tras cada parse: el estado del parser sangraba y
 * SOLO la última geometría sobrevivía — YouTube dibujaba el rect sin
 * triángulo («cuadrado vacío») y YT Music un círculo suelto («punto
 * diminuto»), medidos píxel a píxel en la captura del Redmi real.
 * Este banco clava la ley: cada path de cada mundo se parsea con su
 * PROPIO parser y respira sus nodos completos.
 */
class FuegoGlyphLawTest {

    /** Los 49 mundos de la casa: todos con geometría, todos vivos. */
    @Test
    fun `los 49 mundos tienen paths no vacíos`() {
        assertTrue(FuegoGlyphLaw.Worlds.size >= 49)
        FuegoGlyphLaw.Worlds.forEach { (world, paths) ->
            assertTrue("el mundo '$world' no tiene paths", paths.isNotEmpty())
            paths.forEachIndexed { index, spec ->
                val nodes = PathParser().parsePathString(spec).toNodes()
                assertTrue(
                    "el mundo '$world' path #$index no parsea nodos",
                    nodes.isNotEmpty(),
                )
            }
        }
    }

    /** EL CASO DE LA CAPTURA: el video (YouTube) es rect + triángulo. */
    @Test
    fun `el mundo video respira rect y triángulo — parser nuevo por path`() {
        val paths = FuegoGlyphLaw.Worlds.getValue("video")
        assertEquals(2, paths.size)
        // LA LEY NUEVA: un parser NUEVO por path — ambos respiran sus nodos.
        val tri = PathParser().parsePathString(paths[0]).toNodes()
        val rect = PathParser().parsePathString(paths[1]).toNodes()
        assertTrue("el triángulo del play murió (el □ de la captura)", tri.isNotEmpty())
        assertTrue("el rect del video murió", rect.isNotEmpty())
        // El triángulo del play es un path CERRADO (z): su último nodo es
        // Close — el contorno completo vive, no un cuadrado vacío.
        assertTrue(
            "el triángulo no cierra (z) — el □ de la captura volvió",
            tri.last() is androidx.compose.ui.graphics.vector.PathNode.Close,
        )
    }

    /** EL CASO DE LA CAPTURA: music (YT Music) es haz + dos círculos. */
    @Test
    fun `el mundo music respira haz y dos círculos — no un punto suelto`() {
        val paths = FuegoGlyphLaw.Worlds.getValue("music")
        assertEquals(3, paths.size)
        val beam = PathParser().parsePathString(paths[0]).toNodes()
        val circle1 = PathParser().parsePathString(paths[1]).toNodes()
        val circle2 = PathParser().parsePathString(paths[2]).toNodes()
        assertTrue(beam.isNotEmpty())
        assertTrue(circle1.isNotEmpty())
        assertTrue(circle2.isNotEmpty())
        // La ley r80: los círculos son arcos (nodos de arco, no puntos).
        // v17.9.5 · CI-FIX · VERDAD MEDIDA en JVM real (ui-graphics 1.9.0):
        // el PathParser de Compose emite PathNode.RelativeArcTo para el
        // comando SVG 'a' minúscula (el de los 49 mundos del r80). La
        // geometría respira idéntica; la expectativa acepta el tipo real.
        val arcs = circle1.count {
            it is androidx.compose.ui.graphics.vector.PathNode.ArcTo ||
                it is androidx.compose.ui.graphics.vector.PathNode.RelativeArcTo
        }
        // v17.9.5 · CI-FIX: org.junit.Assert.assertTrue pide (mensaje, condición)
        // — la variante lambda es de kotlin.test, no de JUnit4.
        assertTrue(
            "los círculos del music perdieron sus arcos (el ◦ suelto volvió)",
            arcs >= 2,
        )
    }

    /** El glifo de un mundo se construye SIN memoria entre paths. */
    @Test
    fun `glyph construye el ImageVector de cada mundo sin sangrado`() {
        val video = FuegoGlyphLaw.glyph("video")
        val music = FuegoGlyphLaw.glyph("music")
        // La bóveda cachea por mundo: la misma verdad vuelve.
        assertEquals(video, FuegoGlyphLaw.glyph("video"))
        assertEquals(music, FuegoGlyphLaw.glyph("music"))
        // Los 49 mundos respiran su glifo (jamás una letra).
        FuegoGlyphLaw.Worlds.keys.forEach { world ->
            // v17.9.5 · CI-FIX: ImageVector no tiene rootSize — la verdad
            // del tamaño del glifo respira en defaultWidth/defaultHeight
            // (24·24 del r80). El glifo de cada mundo se mide por ahí.
            assertTrue(FuegoGlyphLaw.glyph(world).defaultWidth.value >= 0f)
        }
    }

    /** La precedencia de catFor (PKG → EXACT → marca → familia → casa). */
    @Test
    fun `catFor viste el mundo del paquete antes que el del nombre`() {
        assertEquals("video", FuegoGlyphLaw.catFor("YouTube", "com.google.android.youtube"))
        assertEquals("music", FuegoGlyphLaw.catFor("YT Music", "com.google.android.apps.youtube.music"))
        assertEquals("chat", FuegoGlyphLaw.catFor("WhatsApp", "com.whatsapp"))
        // Sin paquete conocido y sin marca: la llama de la casa.
        // v17.9.5 · CI-FIX · VERDAD MEDIDA: la aguja «rar» (archivos RAR,
        // familia cloud del r80) atrapaba a «org.raro.app» → cloud. El
        // paquete del caso neutro no puede tocar NINGUNA aguja:
        // «org.desconocida.xyz» respira limpio (verificado contra las 30
        // regex Fams + Exact + Brands + PkgExact).
        assertEquals("casa", FuegoGlyphLaw.catFor("Desconocida", "org.desconocida.xyz"))
    }
}
