// android/app/src/test/kotlin/com/fuego/launcher/PaseLawTest.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v17.9.12 · LA LEY DEL SELLO PASE, PURA Y PROBADA (defecto ④).
//
// El mandato del Director: «juegos, redes y tiendas llevan su PASE;
// música/audio, Telegram y Reddit jamás lo llevan; y lo que el usuario
// haya fijado a mano en FireState manda». El banco prueba la función
// PURA (sin PackageManager) con las apps de la SIEMBRA del CI — las
// mismas cinco que el emulador instala para las capturas 06/07:
//
//   com.fuego.test.game    → PASE   (CATEGORY_GAME + «juego»)
//   com.fuego.test.social  → PASE   (CATEGORY_SOCIAL + «redes»)
//   com.fuego.test.tienda  → PASE   (heurística «tienda» de r80)
//   com.fuego.test.telegram→ SIN    (protegida de ley v15.9.1)
//   com.fuego.test.music   → SIN    (CATEGORY_AUDIO + mundo music)
//   com.reddit.frontpage   → SIN    (orden del Director v17.9.12)
//   com.whatsapp           → PASE   (default del canon)
//   com.google.android.gm  → SIN    (protegida)
// ─────────────────────────────────────────────────────────────────────

package com.fuego.launcher

import android.content.pm.ApplicationInfo
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class PaseLawTest {

    private val undefined = ApplicationInfo.CATEGORY_UNDEFINED
    private val game = ApplicationInfo.CATEGORY_GAME
    private val social = ApplicationInfo.CATEGORY_SOCIAL
    private val audio = ApplicationInfo.CATEGORY_AUDIO
    private val video = ApplicationInfo.CATEGORY_VIDEO

    // ── LA SIEMBRA DEL CI: las cinco de verdad ──────────────────────────

    @Test
    fun el_juego_del_ci_lleva_pase() {
        assertTrue(
            PaseLaw.requierePaseAuto("com.fuego.test.game", "Bosque Juego", game),
        )
        // también sin la categoría declarada (la heurística r80 manda)
        assertTrue(
            PaseLaw.requierePaseAuto("com.fuego.test.game", "Bosque Juego", undefined),
        )
    }

    @Test
    fun la_red_social_del_ci_lleva_pase() {
        assertTrue(
            PaseLaw.requierePaseAuto("com.fuego.test.social", "Redes Amigos", social),
        )
        assertTrue(
            PaseLaw.requierePaseAuto("com.fuego.test.social", "Redes Amigos", undefined),
        )
    }

    @Test
    fun la_tienda_del_ci_lleva_pase() {
        assertTrue(
            PaseLaw.requierePaseAuto("com.fuego.test.tienda", "Tienda Buy", undefined),
        )
        // las tiendas del mundo real (la familia r80 verbatim)
        assertTrue(PaseLaw.requierePaseAuto("com.amazon.mShop.android.shopping", "Amazon Shopping", undefined))
        assertTrue(PaseLaw.requierePaseAuto("com.wallapop", "Wallapop", undefined))
        assertTrue(PaseLaw.requierePaseAuto("com.shein", "SHEIN", undefined))
    }

    @Test
    fun telegram_jamas_lleva_pase() {
        assertFalse(
            PaseLaw.requierePaseAuto("com.fuego.test.telegram", "Telegram Prueba", social),
        )
        // las variantes reales del catálogo del motor
        assertFalse(PaseLaw.requierePaseAuto("org.telegram.messenger", "Telegram", social))
        assertTrue(PaseLaw.esProtegida("org.telegram.messenger", "Telegram"))
    }

    @Test
    fun la_musica_del_ci_jamas_lleva_pase() {
        assertFalse(
            PaseLaw.requierePaseAuto("com.fuego.test.music", "Música Uno", audio),
        )
        // sin la categoría declarada: el mundo music de r80 la vetoa igual
        assertFalse(
            PaseLaw.requierePaseAuto("com.fuego.test.music", "Música Uno", undefined),
        )
        // las de verdad (v2.7.4: la música útil no paga peaje)
        assertFalse(PaseLaw.requierePaseAuto("com.spotify.music", "Spotify", audio))
        assertFalse(PaseLaw.requierePaseAuto("com.google.android.apps.youtube.music", "YT Music", audio))
    }

    @Test
    fun reddit_jamas_lleva_pase_automatico() {
        // el feed infinito VIVÍA en los defaults (decisión r12 del motor);
        // v17.9.12: la orden del Director lo saca del sello automático.
        assertFalse(PaseLaw.requierePaseAuto("com.reddit.frontpage", "Reddit", social))
        assertFalse(PaseLaw.requierePaseAuto("com.fuego.test.reddit", "Reddit Prueba", undefined))
        assertFalse("com.reddit.frontpage" in PaseLaw.DEFAULT_RESTRICTED_APPS)
    }

    // ── EL CANON: los defaults + las categorías oficiales ───────────────

    @Test
    fun los_defaults_del_canon_llevan_pase() {
        for (pkg in listOf(
            "com.whatsapp",
            "com.google.android.youtube",
            "com.instagram.android",
            "com.zhiliaoapp.musically",
            "com.netflix.mediaclient",
        )) {
            assertTrue(pkg, PaseLaw.requierePaseAuto(pkg, pkg, undefined))
        }
    }

    @Test
    fun gmail_es_protegida() {
        assertFalse(PaseLaw.requierePaseAuto("com.google.android.gm", "Gmail", undefined))
        assertTrue(PaseLaw.esProtegida("com.google.android.gm", "Gmail"))
    }

    @Test
    fun el_navegador_por_defecto_lleva_pase() {
        assertTrue(
            PaseLaw.requierePaseAuto(
                "com.navegador.extranio",
                "Navegador Raro",
                undefined,
                esNavegadorPorDefecto = true,
            ),
        )
        assertTrue(PaseLaw.requierePaseAuto("com.android.chrome", "Chrome", undefined))
    }

    @Test
    fun la_app_util_del_ci_jamas_lleva_pase() {
        // la calculadora/ajustes del emulador: mundo settings/tools
        assertFalse(PaseLaw.requierePaseAuto("com.android.settings", "Ajustes", undefined))
        assertFalse(PaseLaw.requierePaseAuto("com.android.calculator2", "Calculadora", undefined))
    }
}
