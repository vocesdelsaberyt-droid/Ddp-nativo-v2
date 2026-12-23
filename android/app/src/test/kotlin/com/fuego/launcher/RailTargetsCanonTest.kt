package com.fuego.launcher

import com.fuego.launcher.ui.screens.DrawerSection
import com.fuego.launcher.ui.screens.PASES_AL_DIA
import com.fuego.launcher.ui.screens.buildSections
import com.fuego.launcher.ui.screens.railTargets
import com.fuego.launcher.ui.state.DrawerApp
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * v18.0.0 · EL BANCO DE LAS DOS LEYES QUE EL REDMI DESTAPÓ.
 *
 * 1 · EL RIEL A–Z (el defecto ②): arrastrar hasta la Y dejaba la lista en
 *     la G. El viejo «sectionIndex × 2» asumía 2 ítems por sección (1
 *     cabecera + 1 fila) — pero una sección con N apps aporta 1 + N. Con
 *     A(3) + G(1): la Y fantasma caía en el índice 4 = la CABECERA DE LA G.
 *     El mapa de verdad (railTargets) es suma prefijada EXACTA.
 * 2 · EL BOLSILLO (el defecto ①): la hoja decía «5 AL DÍA» cuando el canon
 *     renderiza «· passesTotal AL DÍA» con passesTotal:3 — la constante
 *     PASES_AL_DIA clava la ley y el banco la custodia.
 */
class RailTargetsCanonTest {

    // ── El alfabeto de la casa (DrawerRail): A..Z + '#' ──────────────────
    private val letters = ('A'..'Z').map { it.toString() } + listOf("#")

    private fun app(pkg: String, label: String) =
        DrawerApp(packageName = pkg, label = label, realLabel = label)

    /** La casa del Redmi que destapó el defecto: A(3 apps) + G(1) + Y(2). */
    private val sections = listOf(
        DrawerSection("A", listOf(app("a1", "Aurora"), app("a2", "Aviso"), app("a3", "Axón"))),
        DrawerSection("G", listOf(app("g1", "Guardián"))),
        DrawerSection("Y", listOf(app("y1", "YouTube"), app("y2", "YT Music"))),
        DrawerSection("#", listOf(app("h1", "3CX"))),
    )

    @Test
    fun `el defecto del Redmi - la Y ya NO aterriza en la G`() {
        val targets = railTargets(sections, letters)
        // La lista real: A cab=0, filas 1..3, G cab=4, fila 5, Y cab=6.
        // EL ÍNDICE VIEJO: sectionIndex(Y)=2 → 2×2=4 → LA CABECERA DE LA G.
        assertEquals(4, sections.indexOfFirst { it.letter == "Y" } * 2)
        assertEquals("el índice fantasma viejo caía en la G", 4, targets["G"])
        // LA CURA: la Y manda a SU cabecera (índice 6).
        assertEquals(6, targets["Y"])
    }

    @Test
    fun `cada letra presente apunta a su propia cabecera`() {
        val targets = railTargets(sections, letters)
        assertEquals(0, targets["A"])
        assertEquals(4, targets["G"])
        assertEquals(6, targets["Y"])
        assertEquals(9, targets["#"]) // 0..3 A + 4..5 G + 6..8 Y → '#' en 9
    }

    @Test
    fun `las letras sin apps caen en la letra disponible anterior`() {
        val targets = railTargets(sections, letters)
        // B..F no existen: caen en la A (la anterior disponible).
        assertEquals(0, targets["B"])
        assertEquals(0, targets["F"])
        // H..X no existen: caen en la G (la anterior disponible).
        assertEquals(4, targets["H"])
        assertEquals(4, targets["X"])
        // Z no existe: cae en la Y.
        assertEquals(6, targets["Z"])
    }

    @Test
    fun `las letras previas a la primera disponible caen en la primera`() {
        val soloZ = listOf(DrawerSection("Z", listOf(app("z1", "Zumbido"))))
        val targets = railTargets(soloZ, letters)
        assertEquals(0, targets["A"])
        assertEquals(0, targets["Y"])
        assertEquals(0, targets["Z"])
    }

    @Test
    fun `la suma prefijada respeta 1 cabecera + N filas por sección`() {
        val targets = railTargets(sections, letters)
        // A aporta 1+3=4 ítems → la G arranca en 4; G aporta 1+1=2 → Y en 6;
        // Y aporta 1+2=3 → '#' en 9. El total del LazyColumn: 4+2+3+2 = 11.
        assertEquals(11, 4 + 2 + 3 + 2)
        assertEquals(9, targets["#"])
    }

    @Test
    fun `buildSections sigue agrupando con la letra de verdad`() {
        val sec = buildSections(
            listOf(app("1", "Árbol"), app("2", "Barco"), app("3", "3CX")),
            "",
        )
        assertEquals(listOf("A", "B", "#"), sec.map { it.letter })
    }

    // ── EL BOLSILLO DEL CANON (el defecto ①) ────────────────────────────
    @Test
    fun `la casa da TRES pases al día - nunca cinco`() {
        assertEquals(3, PASES_AL_DIA)
        assertTrue("el canon r85 dice passesTotal:3", PASES_AL_DIA == 3)
    }
}
