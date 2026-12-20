package com.fuego.launcher.ui.theme

import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.ui.unit.dp

/**
 * FUEGO · Geometría de radios (Tabla 12 #3 de la auditoría).
 *
 * Escala medida en el CSS compilado: 0, 2, 10, 12, 18, 22 y 99 dp. El
 * borde de 0,5px se redondea a 1px físico en densidad 2 (Tabla 11), por lo
 * que los divisores y hairlines viven en los componentes, no aquí.
 */
object FuegoShape {

    /** Radio 0: foto del anclaje y superficie plana. */
    val Flat = RoundedCornerShape(0.dp)

    /** Radio 2: miniaturas del editor de foto. */
    val XS = RoundedCornerShape(2.dp)

    /** Radio 10: anillo de foco accesible de fila (.fav-row:focus-visible). */
    val SM = RoundedCornerShape(10.dp)

    /** Radio 12: fila agarre, tab-btn y barra de acciones. */
    val MD = RoundedCornerShape(12.dp)

    /** Radio 18: parte superior de las hojas modales. */
    val LG = RoundedCornerShape(18.dp)

    /** Radio 22: tarjetas de ceremonia completas. */
    val XL = RoundedCornerShape(22.dp)

    /** Radio 99: pastillas (chips de rango, indicador home). */
    val Pill = RoundedCornerShape(99.dp)

    /** Hoja inferior: solo las esquinas superiores a 18. */
    val SheetTop = RoundedCornerShape(topStart = 18.dp, topEnd = 18.dp)

    /** Botones pequeños del editor (zoombar, 8px). */
    val Chip = RoundedCornerShape(8.dp)
}
