# v16.2.2 · F4.2 (defecto D-2/P2-1 de la auditoría): este archivo se
# REFERENCIABA en android/app/build.gradle (buildTypes.release con
# minifyEnabled true + proguardFiles …'proguard-rules.pro') pero NO
# existía en el repositorio: la build de release rompía («ProGuard
# configuration file was not found») y, si alguien «lo arreglaba»
# quitando la referencia, R8 ofuscaría los nombres que la reflexión del
# plugin de apps busca — el respaldo nativo de la puerta
# (DeviceAppsPlugin.fuegoPuertaPermite/fuegoAbrirPuerta) moriría en
# silencio (fail-open) y el trasplante de la casa colisionaría con los
# nombres cortos del dex real (la razón histórica del -dontobfuscate).
-dontobfuscate

# Cinturón y tirantes para la reflexión de DeviceAppsPlugin.kt (F4.1 §3):
# con -dontobfuscate los nombres ya sobreviven; las reglas keep
# garantizan que NI un cambio futuro de configuración las rompa.
-keep class com.fuego.launcher.FireState {
    public static boolean lanzamientoPermitido(java.lang.String);
}
-keep class com.fuego.launcher.PeajeDirecto {
    public static final com.fuego.launcher.PeajeDirecto INSTANCE;
    public void abrir(android.content.Context, java.lang.String, java.lang.String);
}
