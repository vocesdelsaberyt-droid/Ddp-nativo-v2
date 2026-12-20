package com.fuego.launcher

import com.fuego.launcher.ui.screens.buildSections
import com.fuego.launcher.ui.state.DrawerApp
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * FUEGO · FASE 4 · LA REGRESIÓN DEL DEFECTO 2 (el cajón de 2 apps).
 *
 * La Fase 3 ordenaba las secciones con un TreeMap cuyo comparador hacía
 * IGUALES a todas las letras («#»→1, resto→0): cada put() PISABA a la
 * sección anterior y SOLO la última letra sobrevivía — la captura real
 * del Redmi mostró «A» + YouTube + YT Music + contador 2 sobre un
 * teléfono con 54 apps. Este banco clava la ley nueva: TODAS las
 * letras respiran, en orden natural, con '#' al final.
 */
class FuegoSectionsTest {

    private fun app(label: String) = DrawerApp(
        packageName = "pkg.${label.lowercase().replace(' ', '_')}",
        label = label,
        realLabel = label,
    )

    @Test
    fun `todas las letras viven — el colapso de la Fase 3 murió`() {
        // 54 apps: 2 por letra A..Z + 2 numéricas.
        // v17.9.5 · CI-FIX · LA LETRA NACE DEL PRIMER CARÁCTER DEL LABEL:
        // «App A Uno» empieza por la 'A' de «App» — las 52 caían TODAS en
        // la sección A (2 secciones, no 27). Cada app respira SU letra al
        // nacer del primer carácter: «A App Uno» → A, «B App Uno» → B…
        val apps = buildList {
            ('A'..'Z').forEach { c ->
                add(app("$c App Uno"))
                add(app("$c App Dos"))
            }
            add(app("1Password"))
            add(app("4Foto Editor"))
        }
        val sections = buildSections(apps, "")
        assertEquals(27, sections.size) // A..Z + '#'
        assertEquals(
            ('A'..'Z').map { it.toString() } + "#",
            sections.map { it.letter },
        )
        // La letra A respira sus DOS apps (la Fase 3 mostraba las de la Z).
        assertEquals(2, sections.first { it.letter == "A" }.apps.size)
        assertEquals("A App Uno", sections.first { it.letter == "A" }.apps.first().label)
        assertEquals(54, sections.sumOf { it.apps.size })
    }

    @Test
    fun `el orden es natural A a Z con numeral al final`() {
        val apps = listOf(
            app("Zeta"), app("Alfa"), app("4Numeros"), app("Bravo"),
        )
        val sections = buildSections(apps, "")
        // v17.9.5 · CI-FIX: el numeral respira AL FINAL (ley de la casa:
        // compareBy { if (it == "#") 1 else 0 }.thenBy { it }) — la
        // expectativa previa lo ponía primero y contradecía su propio título.
        assertEquals(listOf("A", "B", "Z", "#"), sections.map { it.letter })
    }

    @Test
    // v17.9.5 · CI-FIX: los nombres entre backticks NO aceptan «:» (el
    // compilador JVM lo prohíbe en identificadores). El filtro respira
    // con el mismo caso bajo su nombre legal.
    fun `el filtro de la casa contiene sin acentos y sin caja`() {
        val apps = listOf(
            app("YouTube"), app("YT Music"), app("Telegram"),
            app("Música"), app("Cámara Pro"),
        )
        assertEquals(2, buildSections(apps, "mu").sumOf { it.apps.size })
        // v17.9.5 · CI-FIX: «music» es PREFIJO de «Música» — la ley del
        // filtro (contiene, sin acentos, sin caja) atrapa AMBAS: 2, no 1.
        assertEquals(2, buildSections(apps, "music").sumOf { it.apps.size })
        assertEquals(1, buildSections(apps, "CAMARA").sumOf { it.apps.size })
        assertTrue(buildSections(apps, "zzz").isEmpty())
    }

    @Test
    fun `una sola app bajo su letra — el caso de la captura real`() {
        // La captura del Redmi: la sección mostraba «A» con las apps de la
        // última letra. Hoy: cada app vive bajo SU letra.
        val apps = listOf(app("YouTube"), app("YT Music"))
        val sections = buildSections(apps, "")
        assertEquals(1, sections.size)
        assertEquals("Y", sections.single().letter)
        assertEquals(2, sections.single().apps.size)
    }
}
