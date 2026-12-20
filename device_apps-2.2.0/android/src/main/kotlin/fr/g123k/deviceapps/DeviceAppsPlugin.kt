package fr.g123k.deviceapps

import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.os.Build
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.io.ByteArrayOutputStream

class DeviceAppsPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var context: android.content.Context
    private lateinit var channel: MethodChannel

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "g123k.dev/device_apps")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val pm = context.packageManager
        when (call.method) {
            "getInstalledApps" -> {
                val includeSystemApps = call.argument<Boolean>("system_apps") ?: false
                val includeIcons = call.argument<Boolean>("include_icons") ?: false
                val onlyLaunchIntent = call.argument<Boolean>("only_launch_intent") ?: false

                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    PackageManager.GET_META_DATA or
                    if (includeIcons) PackageManager.GET_META_DATA else 0
                } else {
                    @Suppress("DEPRECATION")
                    PackageManager.GET_META_DATA
                }

                val packages = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    pm.getInstalledApplications(PackageManager.GET_META_DATA)
                } else {
                    @Suppress("DEPRECATION")
                    pm.getInstalledApplications(PackageManager.GET_META_DATA)
                }

                val apps = packages
                    .filter { appInfo ->
                        (!onlyLaunchIntent || pm.getLaunchIntentForPackage(appInfo.packageName) != null) &&
                        (includeSystemApps || !appInfo.flags.hasFlag(android.content.pm.ApplicationInfo.FLAG_SYSTEM))
                    }
                    .map { appInfo ->
                        mapOf(
                            "package_name" to appInfo.packageName,
                            "app_name" to pm.getApplicationLabel(appInfo).toString(),
                            "version_code" to (try {
                                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                                    pm.getPackageInfo(appInfo.packageName, 0).longVersionCode.toInt()
                                else
                                    @Suppress("DEPRECATION")
                                    pm.getPackageInfo(appInfo.packageName, 0).versionCode
                            } catch (e: Exception) { 0 }),
                            "version_name" to (try {
                                pm.getPackageInfo(appInfo.packageName, 0).versionName ?: ""
                            } catch (e: Exception) { "" }),
                            "target_sdk_version" to appInfo.targetSdkVersion,
                            "min_sdk_version" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N)
                                appInfo.minSdkVersion else 0,
                            "installed_timestamp" to (try {
                                pm.getPackageInfo(appInfo.packageName, 0).firstInstallTime
                            } catch (e: Exception) { 0L }),
                            "updated_timestamp" to (try {
                                pm.getPackageInfo(appInfo.packageName, 0).lastUpdateTime
                            } catch (e: Exception) { 0L }),
                            "system_app" to appInfo.flags.hasFlag(android.content.pm.ApplicationInfo.FLAG_SYSTEM),
                            "has_launch_intent" to (pm.getLaunchIntentForPackage(appInfo.packageName) != null),
                            "app_icon" to if (includeIcons) {
                                try {
                                    val drawable = pm.getApplicationIcon(appInfo)
                                    drawableToBytes(drawable)
                                } catch (e: Exception) { null }
                            } else null
                        )
                    }
                    .sortedBy { (it["app_name"] as String).lowercase() }

                result.success(apps)
            }
            "getApp" -> {
                val packageName = call.argument<String>("package_name")
                val includeIcon = call.argument<Boolean>("include_icon") ?: false
                try {
                    val appInfo = pm.getApplicationInfo(packageName!!, 0)
                    val pkgInfo = pm.getPackageInfo(packageName, 0)
                    val app = mapOf(
                        "package_name" to appInfo.packageName,
                        "app_name" to pm.getApplicationLabel(appInfo).toString(),
                        "version_code" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P)
                            pkgInfo.longVersionCode.toInt() else pkgInfo.versionCode,
                        "version_name" to (pkgInfo.versionName ?: ""),
                        "target_sdk_version" to appInfo.targetSdkVersion,
                        "min_sdk_version" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N)
                            appInfo.minSdkVersion else 0,
                        "installed_timestamp" to pkgInfo.firstInstallTime,
                        "updated_timestamp" to pkgInfo.lastUpdateTime,
                        "system_app" to appInfo.flags.hasFlag(android.content.pm.ApplicationInfo.FLAG_SYSTEM),
                        "has_launch_intent" to (pm.getLaunchIntentForPackage(packageName) != null),
                        "app_icon" to if (includeIcon) {
                            try {
                                drawableToBytes(pm.getApplicationIcon(appInfo))
                            } catch (e: Exception) { null }
                        } else null
                    )
                    result.success(app)
                } catch (e: Exception) {
                    result.success(null)
                }
            }
            "isAppInstalled" -> {
                val packageName = call.argument<String>("package_name")
                try {
                    pm.getPackageInfo(packageName!!, 0)
                    result.success(true)
                } catch (e: Exception) {
                    result.success(false)
                }
            }
            "openApp" -> {
                val packageName = call.argument<String>("package_name")
                val intent = pm.getLaunchIntentForPackage(packageName!!)
                if (intent != null) {
                    // v16.2.1 · F4.1 §3 (Dopamine Detox Phone) — RESPALDO
                    // NATIVO DE LA PUERTA: este plugin vive en un módulo
                    // Gradle aparte y NO puede importar las clases del app
                    // (com.fuego.launcher) en compilación, pero en el APK
                    // comparten classloader: se consulta POR REFLEXIÓN.
                    // Si FireState dice que el paquete NO puede abrirse
                    // (enemiga sin pase/tregua/peaje), NO se lanza: la
                    // puerta (PeajeDirecto → la respiración del 4º
                    // intento) decide ANTES — cierra la ventana entre
                    // lanzamiento y bloqueo en TODA ruta controlada.
                    // Reflexión fallida = comportamiento original (el
                    // respaldo jamás rompe el plugin para otras apps).
                    if (!fuegoPuertaPermite(context, packageName)) {
                        fuegoAbrirPuerta(context, packageName, pm)
                        result.success(false)
                        return
                    }
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(intent)
                    result.success(true)
                } else {
                    result.success(false)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun drawableToBytes(drawable: Drawable): ByteArray {
        if (drawable is BitmapDrawable) {
            val bitmap = drawable.bitmap
            val stream = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
            return stream.toByteArray()
        }
        return ByteArray(0)
    }
}

/// v16.2.1 · F4.1 §3 (Dopamine Detox Phone) — reflexión hacia
/// com.fuego.launcher.FireState. El plugin es un módulo Gradle aparte
/// y no puede IMPORTAR las clases del app en compilación, pero en el
/// APK final comparten classloader. FAIL-OPEN por diseño: si la
/// reflexión fallara (p. ej. en otra app que reutilice el plugin), el
/// comportamiento es el original de siempre.
private fun fuegoPuertaPermite(context: android.content.Context, pkg: String): Boolean {
    return try {
        val clazz = Class.forName("com.fuego.launcher.FireState")
        val m = clazz.getMethod("lanzamientoPermitido", String::class.java)
        (m.invoke(null, pkg) as? Boolean) ?: true
    } catch (_: Throwable) {
        true
    }
}

/// La puerta del 4º intento (PeajeDirecto.abrir): best-effort — si la
/// reflexión falla, no se rompe nada (la app simplemente no se lanza
/// y Dart ya recibió false).
private fun fuegoAbrirPuerta(
    context: android.content.Context,
    pkg: String,
    pm: android.content.pm.PackageManager
) {
    try {
        val clazz = Class.forName("com.fuego.launcher.PeajeDirecto")
        val instancia = clazz.getDeclaredField("INSTANCE").get(null)
        val label = try {
            pm.getApplicationLabel(pm.getApplicationInfo(pkg, 0)).toString()
        } catch (_: Exception) { pkg }
        clazz.getMethod(
            "abrir",
            android.content.Context::class.java,
            String::class.java,
            String::class.java
        ).invoke(instancia, context, pkg, label)
    } catch (_: Throwable) {
    }
}

private fun Int.hasFlag(flag: Int): Boolean = (this and flag) == flag
