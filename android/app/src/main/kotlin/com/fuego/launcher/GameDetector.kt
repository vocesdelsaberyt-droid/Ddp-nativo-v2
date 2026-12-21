// android/app/src/main/kotlin/com/fuego/launcher/GameDetector.kt
// ─────────────────────────────────────────────────────────────────────
// FUEGO v2.5.17 — GameDetector.
//
// Detecta automáticamente si una app es un videojuego usando 3 capas:
//   1. ApplicationInfo.category == CATEGORY_GAME (API oficial Android 8+)
//   2. Lista curada de package names de juegos populares
//   3. Whitelist de excepciones (chess.com, etc.)
//
// Minimalist Phone NO auto-detecta juegos — nosotros SÍ.

package com.fuego.launcher

import android.content.Context
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager

object GameDetector {

    // Capa 3: Whitelist de juegos que SÍ queremos permitir.
    private val GAME_WHITELIST: Set<String> = setOf(
        "com.chess",                    // chess.com
        "com.chessplayzone",            // Chess Play & Learn (variante)
        "com.lichapp.lichess",          // Lichess (ajedrez)
        "org.lichess.alpha",            // Lichess alpha (v2.9.26: corregido de lishu)
        // Añadir aquí otros juegos permitidos
    )

    // Capa 2: Lista curada de juegos que NO declaran appCategory="game".
    // Top juegos populares en Google Play (España/Latam 2026).
    private val GAME_BLOCKLIST: Set<String> = setOf(
        // Supercell
        "com.supercell.clashroyale",
        "com.supercell.clashofclans",
        "com.supercell.brawlstars",
        "com.supercell.squadlands",
        // miHoYo / HoYoverse
        "com.miHoYo.GenshinImpact",
        "com.miHoYo.HoK",
        "com.miHoYo.staraiups",         // Honkai Star Rail
        "com.miHoYo.bh3.mi",            // Honkai Impact 3rd
        "com.HoYoverse.hkrpgoversea",   // Honkai Star Rail (nuevo)
        "com.HoYoverse.Nap",            // Zenless Zone Zero
        // Tencent / Battle Royale
        "com.tencent.ig",               // PUBG Mobile
        "com.tencent.tmgp.pubgmhd",     // PUBG Mobile (China)
        "com.dts.freefireth",           // Free Fire
        "com.dts.freefiremax",          // Free Fire MAX
        "com.garena.game.codm",         // Call of Duty Mobile
        "com.riotgames.league.wildrift", // League of Legends Wild Rift
        "com.riotgames.valorant",       // Valorant Mobile
        // King / Casual
        "com.king.candycrushsaga",
        "com.king.candycrushsodasaga",
        "com.king.farmheroessaga",
        "com.king.blossomblast",
        // EA
        "com.ea.game.pvz2_row",         // Plants vs Zombies 2
        "com.ea.game.pvzfree_row",
        "com.ea.games.simsfreeplay_row",
        // Roblox / Minecraft
        "com.roblox.client",
        "com.mojang.minecraftpe",
        // Nintendo
        "com.nintendo.nso",
        "com.nintendo.zara",
        // Niantic
        "com.nianticlabs.pokemongo",
        "com.nianticlabs.pikmin",
        "com.nianticproject.ingress",
        // Otros populares
        "com.innersloth.spacemafia",    // Among Us
        "com.ludo.king",
        "com.androidesk.androidsolitaire",
        "com.maginteractive.wordsalad", // Wordle
        "com.wordswithfriends.free",
        "com.zynga.livepoker",
        "com.playrix.township",
        "com.playrix.homescapes",
        "com.playrix.gardenscapes",
        "com.outfit7.mytalkingtomfree",
        "com.outfit7.mytalkingtom2",
        "com.outfit7.mytalkingangelafree",
        // Stumble Guys, Fall Guys
        "com.kitkagames.fallbuddies",
        "com.fallguys.mobile",
        // Asphalt, FIFA, NBA
        "com.gameloft.android.ANMP.GloftA8HM", // Asphalt 8
        "com.gameloft.android.ANMP.GloftA9HM", // Asphalt 9
        "com.ea.gp.fifamobile",
        "com.nba.qa",                   // NBA 2K Mobile
        // Hyper Front, Valorant clones
        "com.netease.h73md",
        "com.dts.kraftbro",             // Craft Battle
        // Coin Master, Board Kings
        "com.moonactive.coinmaster",
        "com.jellybtn.boardkings",
        // Bingo, Casino
        "com.beroberobingo.bingo",
        "com.zynga.bingoblitz",
        // Otros
        "com.halfbrick.fruitninjafree",
        "com.kiloo.subwaysurf",
        "com.imangi.templerun2",
        "com.disney.subwayandroid",
        "com.miHoYo.genshinimpact",
        "com.netease.l10na",
        "com.blizzard.diablo_immortal",
        "com.blizzard.wtcg.hearthstone",
        "com.netease.h55na",            // Marvel Duel
        "com.lilithgame.roc.gp",        // Rise of Kingdoms
        "com.lilithgame.slg.gp",        // AFK Arena
        "com.funplus.sparta.zs",        // State of Survival
        // Brawl Stars clones
        "com.blizzard.diablo_immortal_cn",
        // Stumble Guys
        "com.kitkagames.fallbuddies",
        // Otros puzzle
        "com.peoplefun.wordcross",
        "com.peoplefun.wordscapes",
        "com.peoplefun.blockscapes",
        // Otros casuales
        "com.gramgames.mergedragons",
        "com.gramgames.mergemagic",
        "com.plarium.plarloader",       // Raid Shadow Legends
        "com.plarium.raidlegends",
        // Otros
        "com.gemapps.blockpuzzle",
        "com.jewels.stars.eliminatepuzzle",
        "com.bitmango.go.blockpuzzle"
        // v2.9.26: eliminado com.supercell.id (no es juego, es app de cuenta).
        // v2.9.26: eliminado com.simplemobiletools.clock (no es juego, es reloj).
    )

    /**
     * Devuelve true si la app con [packageName] debe considerarse un juego
     * y por tanto bloquearse por defecto en Fuego Launcher.
     */
    fun isGame(context: Context, packageName: String): Boolean {
        // 0. Whitelist SIEMPRE gana.
        if (packageName in GAME_WHITELIST) return false

        // 1. Blocklist curada.
        if (packageName in GAME_BLOCKLIST) return true

        // 2. API oficial ApplicationInfo.category (API 26+).
        return try {
            val pm = context.packageManager
            val ai = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
                pm.getApplicationInfo(
                    packageName,
                    PackageManager.ApplicationInfoFlags.of(0L)
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getApplicationInfo(packageName, 0)
            }
            ai.category == ApplicationInfo.CATEGORY_GAME
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    /**
     * v17.9.12 · LA LEY PURA DEL SELLO (PaseLaw): ¿el paquete vive en la
     * blocklist curada de juegos? Sin Context, sin PackageManager — la
     * misma lista que el canal listGames devuelve al motor Dart.
     */
    fun esJuegoCurado(packageName: String): Boolean =
        packageName !in GAME_WHITELIST && packageName in GAME_BLOCKLIST

    /**
     * Devuelve todos los packages de apps instaladas (con launcher intent)
     * que son juegos.
     * v2.9.14: ahora corre en background thread vía coroutine.
     * Antes, hacía queryIntentActivities + getApplicationInfo por cada app
     * en el main thread → 500ms+ de jank con 100+ apps.
     */
    fun listInstalledGames(context: Context): List<String> {
        val pm = context.packageManager
        val launcherIntent = android.content.Intent(
            android.content.Intent.ACTION_MAIN, null
        ).addCategory(android.content.Intent.CATEGORY_LAUNCHER)

        // v2.9.14: usar ResolveInfoFlags en API 33+ (evita deprecation warning).
        val resolveInfos = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(launcherIntent, PackageManager.ResolveInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(launcherIntent, 0)
        }

        return resolveInfos
            .map { it.activityInfo.packageName }
            .filter { isGame(context, it) }
    }
}
