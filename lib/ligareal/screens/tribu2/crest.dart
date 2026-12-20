// ═══ LOS ESCUDOS — puerto 1:1 de CREST_LIB/SHIELD_SHAPES/TINTS/FIELDS/
//     EDGES/CRESTS + crestSVG del canon FUEGO-v37.19 (líneas 10856-11092).
//     Se emiten como SVG string y se pintan con flutter_svg al mismo
//     tamaño px que el HTML (s × s·1.15, o ×1.4 con timbre).
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../theme/fuego_tokens.dart';

class CrestDef {
  final String bg, st, motif;
  const CrestDef(this.bg, this.st, this.motif);
}

/// CREST_LIB — 24 motivos, cadenas EXACTAS del canon.
const kCrestLib = <String, CrestDef>{
  'rayo': CrestDef('rgba(255,209,102,.17)', '#FFD166',
      '<path d="M20 11.5C16.8 15.8 15 19.2 15 22.6A5 5 0 0 0 25 22.6C25 19.2 23.2 15.8 20 11.5Z" fill="#FFD166"/><path d="M20 17.8C18.6 19.6 17.8 21 17.8 22.6A2.2 2.2 0 0 0 22.2 22.6C22.2 21 21.4 19.6 20 17.8Z" fill="#FFF3D9"/><path d="M9.5 13l2.4 1.2M30.5 13l-2.4 1.2M12 29.5l2-1.5M28 29.5l-2-1.5" stroke="#FFD166" stroke-width="1.4" stroke-linecap="round" opacity=".8"/>'),
  'ceniza': CrestDef('rgba(140,135,125,.13)', '#8A8579',
      '<path d="M20 12.5C17.2 16.4 15.6 19.4 15.6 22.6A4.4 4.4 0 0 0 24.4 22.6C24.4 19.4 22.8 16.4 20 12.5Z" fill="none" stroke="#C9C2B4" stroke-width="1.6" stroke-linejoin="round"/><path d="M18.2 24.5L20 21.5L21.4 24.8" stroke="#FF5A3C" stroke-width="1.5" stroke-linecap="round"/><path d="M14.8 28.6h3M22.2 28.6h3" stroke="#FF5A3C" stroke-width="1.3" stroke-linecap="round" opacity=".7"/>'),
  'volcan': CrestDef('rgba(255,90,60,.14)', '#FF5A3C',
      '<path d="M20 15L27.5 30H12.5L20 15Z" fill="#3A1A12" stroke="#FF5A3C" stroke-width="1.5" stroke-linejoin="round"/><path d="M18.3 24.5L20 20.5L21.7 24.5Z" fill="#FFD166"/><path d="M20 15v-2.6" stroke="#FF5A3C" stroke-width="1.5" stroke-linecap="round"/>'),
  'faro': CrestDef('rgba(255,209,102,.10)', '#E8B84B',
      '<rect x="17.2" y="17" width="5.6" height="12" rx="1" fill="none" stroke="#E8B84B" stroke-width="1.5"/><circle cx="20" cy="14.8" r="2.3" fill="#FFD166"/><path d="M16.6 14.8L12 13M23.4 14.8L28 13M16.9 16.2L13 16.8M23.1 16.2L27 16.8" stroke="#FFD166" stroke-width="1.2" stroke-linecap="round" opacity=".85"/>'),
  'sol': CrestDef('rgba(255,138,31,.14)', '#FF8A1F',
      '<circle cx="20" cy="22" r="5.2" fill="#FF8A1F"/><circle cx="20" cy="22" r="2.2" fill="#FFD166"/><path d="M20 12.8v2.6M20 28.6v2.6M10.8 22h2.6M26.6 22h2.6M13.5 15.5l1.8 1.8M24.7 26.7l1.8 1.8M26.5 15.5l-1.8 1.8M15.3 26.7l-1.8 1.8" stroke="#FF8A1F" stroke-width="1.3" stroke-linecap="round"/>'),
  'brasa': CrestDef('rgba(199,90,36,.16)', '#C75A24',
      '<path d="M20 14.5l3.4 5-3.4 5-3.4-5Z" fill="#FF8A1F"/><path d="M12.5 24.5l2.4 3.5-2.4 3.5-2.4-3.5Z" fill="#C75A24"/><path d="M27.5 24.5l2.4 3.5-2.4 3.5-2.4-3.5Z" fill="#C75A24"/>'),
  'cometa': CrestDef('rgba(122,200,255,.13)', '#7AC8FF',
      '<circle cx="24.5" cy="16.5" r="3.4" fill="#7AC8FF"/><path d="M21.5 18.5C17 21 12.5 24.5 9.5 28.5" stroke="#7AC8FF" stroke-width="1.8" stroke-linecap="round" opacity=".65"/><path d="M20 21.5C16.5 23.5 13.5 26 11.5 28.8" stroke="#BFE2FF" stroke-width="1" stroke-linecap="round" opacity=".4"/>'),
  'marea': CrestDef('rgba(53,196,181,.13)', '#35C4B5',
      '<path d="M10 24.5c1.8-2 3.6-2 5.4 0s3.6 2 5.4 0 3.6-2 5.4 0 2.4 1.6 3.8.8" stroke="#35C4B5" stroke-width="1.7" stroke-linecap="round"/><path d="M10 29c1.8-2 3.6-2 5.4 0s3.6 2 5.4 0 3.6-2 5.4 0 2.4 1.6 3.8.8" stroke="#35C4B5" stroke-width="1.4" stroke-linecap="round" opacity=".55"/><path d="M20 12.5C17.6 15.8 16.4 18.2 16.4 20.4A3.6 3.6 0 0 0 23.6 20.4C23.6 18.2 22.4 15.8 20 12.5Z" fill="#7AE8DC"/>'),
  'eco': CrestDef('rgba(125,214,108,.13)', '#7DD66C',
      '<path d="M20 13C15.5 17 13.8 20.6 13.8 24A6.2 6.2 0 0 0 20 30 6.2 6.2 0 0 0 26.2 24C26.2 20.6 24.5 17 20 13Z" fill="none" stroke="#7DD66C" stroke-width="1.6"/><path d="M20 30c-3-1.4-4.6-3.6-4.6-6.2 0-2 1-4 2.8-5.8" stroke="#7DD66C" stroke-width="1.2" stroke-linecap="round" opacity=".6"/>'),
  'luna': CrestDef('rgba(201,184,232,.13)', '#C9B8E8',
      '<path d="M24.5 14.5A8.2 8.2 0 1 0 24.5 29.5 6.6 6.6 0 0 1 24.5 14.5Z" fill="#C9B8E8" opacity=".9"/><circle cx="26.8" cy="18" r="1.1" fill="#FFF3D9"/>'),
  'chispa': CrestDef('rgba(255,233,184,.12)', '#FFE9B8',
      '<path d="M20 11.5l2.6 8.4 8.4 2.6-8.4 2.6L20 33.5l-2.6-8.4-8.4-2.6 8.4-2.6Z" fill="#FFE9B8"/><path d="M20 18.4l1.2 3.6 3.6 1.2-3.6 1.2-1.2 3.6-1.2-3.6-3.6-1.2 3.6-1.2Z" fill="#FFF7E6"/>'),
  'corona': CrestDef('rgba(255,209,102,.12)', '#FFD166',
      '<path d="M12.5 29.5L10.5 17l6.8 4.6L20 14.2l2.7 7.4 6.8-4.6-2 12.5Z" fill="none" stroke="#FFD166" stroke-width="1.7" stroke-linejoin="round"/><path d="M12.5 32h15" stroke="#FFD166" stroke-width="1.7" stroke-linecap="round"/><circle cx="10.5" cy="15" r="1.2" fill="#FFE9B8"/><circle cx="20" cy="12.2" r="1.2" fill="#FFE9B8"/><circle cx="29.5" cy="15" r="1.2" fill="#FFE9B8"/>'),
  'espada': CrestDef('rgba(201,212,222,.10)', '#C9D4DE',
      '<path d="M20 11l2.4 5v11.6h-4.8V16Z" fill="none" stroke="#C9D4DE" stroke-width="1.6" stroke-linejoin="round"/><path d="M14.6 27.6h10.8" stroke="#C9D4DE" stroke-width="1.7" stroke-linecap="round"/><path d="M20 27.6v6" stroke="#C9D4DE" stroke-width="1.7" stroke-linecap="round"/><circle cx="20" cy="35.6" r="1.5" fill="#E4EDF4"/>'),
  'montana': CrestDef('rgba(140,167,232,.11)', '#8CA7E8',
      '<path d="M6.5 31.5l7.5-13 4.4 7 3.1-4.6 8 10.6Z" fill="#131B2E" stroke="#8CA7E8" stroke-width="1.5" stroke-linejoin="round"/><path d="M14 18.5l2.2 3.6 2-2.6" stroke="#FFE9B8" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round" fill="none"/><path d="M21.5 20.9l2.4 3.2 2.5-3.4" stroke="#FFE9B8" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round" fill="none"/><path d="M9 34.6h22" stroke="#8CA7E8" stroke-width="1.4" stroke-linecap="round" opacity=".7"/>'),
  'viento': CrestDef('rgba(122,200,255,.11)', '#7AC8FF',
      '<path d="M11 18.5c4.5-3.2 10-3.4 14.5-1.2" stroke="#7AC8FF" stroke-width="1.8" stroke-linecap="round" fill="none"/><path d="M9 24.5c5.5-3.4 13-3.6 18.5-.6" stroke="#7AC8FF" stroke-width="1.8" stroke-linecap="round" fill="none" opacity=".8"/><path d="M12 30.5c4-2.2 9-2.4 13.4-.5" stroke="#7AC8FF" stroke-width="1.6" stroke-linecap="round" fill="none" opacity=".55"/><circle cx="28.6" cy="16" r="1.7" fill="#BFE2FF"/>'),
  'gota': CrestDef('rgba(53,196,181,.13)', '#35C4B5',
      '<path d="M20 12c4.6 6 7.2 9.9 7.2 13.5a7.2 7.2 0 0 1-14.4 0C12.8 21.9 15.4 18 20 12Z" fill="none" stroke="#35C4B5" stroke-width="1.7" stroke-linejoin="round"/><path d="M16.8 26.8a3.2 3.2 0 0 0 2.2 3" stroke="#7AE8DC" stroke-width="1.3" stroke-linecap="round" fill="none"/>'),
  'martillo': CrestDef('rgba(232,184,75,.11)', '#E8B84B',
      '<path d="M12 15.5h16v8H12Z" fill="none" stroke="#E8B84B" stroke-width="1.7" stroke-linejoin="round"/><path d="M12 15.5l3-3h10l3 3" stroke="#E8B84B" stroke-width="1.4" stroke-linejoin="round" fill="none"/><path d="M18.6 23.5h2.8v13.5h-2.8Z" fill="#8A5B22"/><path d="M18.6 23.5h2.8v13.5h-2.8Z" stroke="#E8B84B" stroke-width="1" fill="none" opacity=".6"/><path d="M29.5 12.4l1.5 2.4" stroke="#FFD166" stroke-width="1.2" stroke-linecap="round"/>'),
  'trueno': CrestDef('rgba(255,181,61,.13)', '#FFB53D',
      '<path d="M22.8 11.5L13.5 24h5.7L16.4 33.5 26.5 20.5h-5.7Z" fill="#FFB53D"/><path d="M20.9 16.8L17.9 21h2.7l-1.4 4.4 4.4-6h-2.7Z" fill="#FFF3D9"/>'),
  'estrella': CrestDef('rgba(255,209,102,.12)', '#FFD166',
      '<g transform="translate(8.2,11.6)"><path d="M12 1.9l3.1 6.3 6.9 1-5 4.9 1.2 6.9L12 17.7l-6.2 3.3 1.2-6.9-5-4.9 6.9-1z" fill="#FFD166"/></g>'),
  'ancla': CrestDef('rgba(122,200,255,.12)', '#7AC8FF',
      '<circle cx="20" cy="14.2" r="2.5" fill="none" stroke="#7AC8FF" stroke-width="1.6"/><path d="M20 16.7v15.2" stroke="#7AC8FF" stroke-width="1.8" stroke-linecap="round"/><path d="M14.6 20.6h10.8" stroke="#7AC8FF" stroke-width="1.6" stroke-linecap="round"/><path d="M11.6 25.2c.6 4.3 4.1 7.2 8.4 7.2s7.8-2.9 8.4-7.2" fill="none" stroke="#7AC8FF" stroke-width="1.7" stroke-linecap="round"/><path d="M11.6 25.2l-2.6 1.2 1.6-3.8ZM28.4 25.2l2.6 1.2-1.6-3.8Z" fill="#7AC8FF"/>'),
  'hoja': CrestDef('rgba(125,214,108,.12)', '#7DD66C',
      '<path d="M14.5 32.5C13 24 16.5 15.5 25 11.5c2 6.5.5 15.5-6 20-1.6 1-3.4 1.4-4.5 1Z" fill="none" stroke="#7DD66C" stroke-width="1.7" stroke-linejoin="round"/><path d="M24 13.5C20.5 18 17.5 24 16.5 30.5" stroke="#7DD66C" stroke-width="1.3" stroke-linecap="round" opacity=".7" fill="none"/><path d="M14.5 32.5l-2.8 2.8" stroke="#7DD66C" stroke-width="1.6" stroke-linecap="round"/>'),
  'llave': CrestDef('rgba(255,209,102,.13)', '#FFD166',
      '<circle cx="14.8" cy="15.8" r="4.2" fill="none" stroke="#FFD166" stroke-width="1.8"/><path d="M17.9 18.9L28 29" stroke="#FFD166" stroke-width="1.9" stroke-linecap="round"/><path d="M23.6 24.6l3.1 3.1M21 27.2l2.3 2.3" stroke="#FFD166" stroke-width="1.8" stroke-linecap="round"/>'),
  'torre': CrestDef('rgba(201,212,222,.10)', '#C9D4DE',
      '<path d="M13.5 33.5V16h2.2v-2.8h2.6V16h3.4v-2.8h2.6V16h2.2v17.5Z" fill="none" stroke="#C9D4DE" stroke-width="1.6" stroke-linejoin="round"/><path d="M18 33.5v-4a2 2 0 0 1 4 0v4" fill="#C9D4DE" opacity=".85" stroke="none"/><path d="M20 19.5v3.4" stroke="#C9D4DE" stroke-width="1.4" stroke-linecap="round"/><path d="M10.5 33.5h19" stroke="#C9D4DE" stroke-width="1.4" stroke-linecap="round" opacity=".65"/>'),
  'alba': CrestDef('rgba(255,138,31,.12)', '#FF8A1F',
      '<path d="M13.5 28a6.5 6.5 0 0 1 13 0Z" fill="#FF8A1F" opacity=".92"/><path d="M20 15.8v3.4M14.5 17.4l1.9 2.8M25.5 17.4l-1.9 2.8" stroke="#FFD166" stroke-width="1.4" stroke-linecap="round"/><path d="M9 30.8h22" stroke="#FF8A1F" stroke-width="1.6" stroke-linecap="round"/>'),
};

class ShieldShape {
  final String nm, out, inn;
  const ShieldShape(this.nm, this.out, this.inn);
}

/// SHIELD_SHAPES — 21 siluetas (orden EXACTO del canon para la herrería).
const kShieldShapes = <String, ShieldShape>{
  'clasico': ShieldShape('CLÁSICO', 'M20 2.5L36 8V23C36 33.5 29 40 20 43.5C11 40 4 33.5 4 23V8Z', 'M20 6L32.5 10.5V22.5C32.5 30.5 27 35.8 20 38.8C13 35.8 7.5 30.5 7.5 22.5V10.5Z'),
  'redondo': ShieldShape('REDONDO', 'M20 5A17.5 17.5 0 1 0 20 40A17.5 17.5 0 1 0 20 5Z', 'M20 9.5A13 13 0 1 0 20 35.5A13 13 0 1 0 20 9.5Z'),
  'iberico': ShieldShape('IBÉRICO', 'M20 1.5L37 13V24C37 34.5 29 41 20 44.5C11 41 3 34.5 3 24V13Z', 'M20 6.5L32 15.5V23.5C32 31.5 26.5 37 20 40C13.5 37 8 31.5 8 23.5V15.5Z'),
  'suizo': ShieldShape('SUIZO', 'M4 4C10 8.4 30 8.4 36 4V22C36 33.5 29 40 20 43.5C11 40 4 33.5 4 22Z', 'M8.5 9.5C13.5 12.4 26.5 12.4 31.5 9.5V22C31.5 30.6 26.5 36.2 20 39C13.5 36.2 8.5 30.6 8.5 22Z'),
  'espanol': ShieldShape('ESPAÑOL', 'M7 3H33C34.7 3 36 4.5 36 6.5V22C36 33.5 29 40 20 43.5C11 40 4 33.5 4 22V6.5C4 4.5 5.3 3 7 3Z', 'M9 7H31V22C31 30.4 26 36 20 39C14 36 9 30.4 9 22Z'),
  'rombo': ShieldShape('ROMBO', 'M20 1.5L37 23L20 44.5L3 23Z', 'M20 7L32.5 23L20 39L7.5 23Z'),
  'hexagono': ShieldShape('HEXÁGONO', 'M13 2.5H27L36 11.5V26.5L20 44.5L4 26.5V11.5Z', 'M14.5 6.5H25.5L32 13.5V25L20 39.5L8 25V13.5Z'),
  'banderin': ShieldShape('BANDERÍN', 'M6 3H34V36L20 44.5L6 36Z', 'M9.5 6.5H30.5V33.5L20 40L9.5 33.5Z'),
  'punta': ShieldShape('PUNTA', 'M5 4H35V18L20 44.5L5 18Z', 'M8.5 7.5H31.5V16.5L20 37.5L8.5 16.5Z'),
  'torre': ShieldShape('TORRE', 'M6 3H12V9H17V3H23V9H28V3H34V22C34 33.5 28 40 20 43.5C12 40 6 33.5 6 22Z', 'M9.5 6.5H13V11.5H16V6.5H24V11.5H27V6.5H30.5V21C30.5 30.4 26 36.2 20 39C14 36.2 9.5 30.4 9.5 21Z'),
  'estela': ShieldShape('ESTELA', 'M20 2.5L36 8V23L31 26.5L36 30.5C34.5 37.5 28 41.3 20 43.5C12 41.3 5.5 37.5 4 30.5L9 26.5L4 23V8Z', 'M20 6.5L32 10.5V22.5L27.5 25.5L32 29C30.8 34.3 26 37.3 20 39.3C14 37.3 9.2 34.3 8 29L12.5 25.5L8 22.5V10.5Z'),
  'cuspula': ShieldShape('CÚPULA', 'M4 22C4 10 11 3.5 20 3.5C29 3.5 36 10 36 22C36 33.5 29 40 20 43.5C11 40 4 33.5 4 22Z', 'M8 22C8 12.5 13.5 7 20 7C26.5 7 32 12.5 32 22C32 30.4 27 36 20 39C13 36 8 30.4 8 22Z'),
  'polaco': ShieldShape('POLACO', 'M20 2.5C29.5 2.5 36 9.5 36 18.5C36 30 28.5 39.5 20 44.5C11.5 39.5 4 30 4 18.5C4 9.5 10.5 2.5 20 2.5Z', 'M20 6.5C27.4 6.5 32.4 12 32.4 19C32.4 28.6 26.2 36.2 20 40.6C13.8 36.2 7.6 28.6 7.6 19C7.6 12 12.6 6.5 20 6.5Z'),
  'hungaro': ShieldShape('HÚNGARO', 'M4 3H15C15 9 25 9 25 3H36V22C36 33.5 29 40 20 43.5C11 40 4 33.5 4 22Z', 'M7 6.5H14.2C14.2 10.8 25.8 10.8 25.8 6.5H33V21.5C33 31 27 36.8 20 39.8C13 36.8 7 31 7 21.5Z'),
  'frances': ShieldShape('FRANCÉS', 'M5 3H35V29C35 37.5 28.5 43 20 43.5C11.5 43 5 37.5 5 29Z', 'M8 6.5H32V28.5C32 35.4 27 39.9 20 40.4C13 39.9 8 35.4 8 28.5Z'),
  'gotaf': ShieldShape('GOTA', 'M20 2.5C28.5 8.5 34.5 13.5 34.5 22.5C34.5 33 28 40 20 43.5C12 40 5.5 33 5.5 22.5C5.5 13.5 11.5 8.5 20 2.5Z', 'M20 7C26.8 11.8 31.2 15.8 31.2 23C31.2 31.4 26.2 37.2 20 40.4C13.8 37.2 8.8 31.4 8.8 23C8.8 15.8 13.2 11.8 20 7Z'),
  'lente': ShieldShape('LENTE', 'M20 2C27.5 11 27.5 35.5 20 44.5C12.5 35.5 12.5 11 20 2Z', 'M20 7C24.9 13.6 24.9 32.6 20 39.4C15.1 32.6 15.1 13.6 20 7Z'),
  'arco': ShieldShape('ARCO', 'M4 43.5H36V14C36 7.5 29 3 20 3C11 3 4 7.5 4 14Z', 'M7.5 40H32.5V14.5C32.5 9.5 27 6.5 20 6.5C13 6.5 7.5 9.5 7.5 14.5Z'),
  'corazon': ShieldShape('CORAZÓN', 'M20 44.5C6 34 3 25.5 3 18.5C3 11 8.5 5.5 15 5.5C17.5 5.5 19.5 7 20 8.5C20.5 7 22.5 5.5 25 5.5C31.5 5.5 37 11 37 18.5C37 25.5 34 34 20 44.5Z', 'M20 40C8 31 6 24.5 6 18.8C6 12.8 10.4 8.5 15.2 8.5C17.4 8.5 19.2 9.8 20 11C20.8 9.8 22.6 8.5 24.8 8.5C29.6 8.5 34 12.8 34 18.8C34 24.5 32 31 20 40Z'),
  'flecha': ShieldShape('FLECHA', 'M20 1.5L36 9.5L20 44.5L4 9.5Z', 'M20 6.5L31 11.5L20 37.5L9 11.5Z'),
  'placa': ShieldShape('PLACA', 'M8 3H32L37 8V38L32 43.5H8L3 38V8Z', 'M10.5 6.5H29.5L33.5 10.5V35.5L29.5 39.5H10.5L6.5 35.5V10.5Z'),
};

const kCrestNames = {
  'rayo': 'LLAMA', 'ceniza': 'CENIZA', 'volcan': 'VOLCÁN', 'faro': 'FARO', 'sol': 'SOL',
  'brasa': 'BRASA', 'cometa': 'COMETA', 'marea': 'MAREA', 'eco': 'ECO', 'luna': 'LUNA',
  'chispa': 'CHISPA', 'corona': 'CORONA', 'espada': 'ESPADA', 'montana': 'MONTAÑA', 'viento': 'VIENTO',
  'gota': 'GOTA', 'martillo': 'MARTILLO', 'trueno': 'TRUENO', 'estrella': 'ESTRELLA', 'alba': 'ALBA',
  'ancla': 'ANCLA', 'hoja': 'HOJA', 'llave': 'LLAVE', 'torre': 'TORRE',
};

class TintDef {
  final String nm, bg, st;
  const TintDef(this.nm, this.bg, this.st);
}

const kShieldTints = <String, TintDef>{
  'oro': TintDef('ORO VIEJO', 'rgba(255,209,102,.20)', '#FFD166'),
  'brasa': TintDef('BRASA', 'rgba(255,138,31,.18)', '#FF8A1F'),
  'lava': TintDef('LAVA', 'rgba(255,90,60,.16)', '#FF5A3C'),
  'mar': TintDef('MAR', 'rgba(53,196,181,.16)', '#35C4B5'),
  'bosque': TintDef('BOSQUE', 'rgba(125,214,108,.16)', '#7DD66C'),
  'noche': TintDef('NOCHE', 'rgba(201,184,232,.16)', '#C9B8E8'),
  'ceniza': TintDef('CENIZA', 'rgba(140,135,125,.16)', '#8A8579'),
  'sangre': TintDef('SANGRE', 'rgba(229,72,77,.17)', '#E5484D'),
  'cobre': TintDef('COBRE', 'rgba(217,138,95,.18)', '#D98A5F'),
  'plata': TintDef('PLATA', 'rgba(201,212,222,.15)', '#C9D4DE'),
  'tinta': TintDef('TINTA', 'rgba(143,167,232,.16)', '#8FA7E8'),
  'jade': TintDef('JADE', 'rgba(63,191,159,.15)', '#3FBF9F'),
  'carbon': TintDef('CARBÓN', 'rgba(70,64,56,.24)', '#B8AE9C'),
  'oliva': TintDef('OLIVA', 'rgba(168,181,69,.15)', '#A8B545'),
  'vino': TintDef('VINO', 'rgba(164,74,94,.18)', '#A44A5E'),
};

class FieldDef {
  final String nm, pat;
  const FieldDef(this.nm, [this.pat = '']);
}

const kShieldFields = <String, FieldDef>{
  'liso': FieldDef('LISO'),
  'jalones': FieldDef('JALONES', '<rect x="5.5" y="2" width="5" height="42" fill="rgba(255,209,102,.13)"/><rect x="17.5" y="2" width="5" height="42" fill="rgba(255,209,102,.13)"/><rect x="29.5" y="2" width="5" height="42" fill="rgba(255,209,102,.13)"/>'),
  'faja': FieldDef('FAJA', '<rect x="2" y="19" width="36" height="8" fill="rgba(255,209,102,.15)"/>'),
  'cuartel': FieldDef('CUARTEL', '<rect x="2" y="2" width="18" height="21" fill="rgba(255,209,102,.12)"/><rect x="20" y="23" width="18" height="21" fill="rgba(255,209,102,.12)"/>'),
  'banda': FieldDef('BANDA', '<path d="M2 36L36 2h4.5v6.5L8.5 43H2Z" fill="rgba(255,209,102,.14)"/>'),
  'punta': FieldDef('PUNTA', '<path d="M3 9L20 25L37 9V43H3Z" fill="rgba(255,209,102,.12)"/>'),
  'burela': FieldDef('BURELA', '<rect x="2" y="9.5" width="36" height="4.6" fill="rgba(255,209,102,.13)"/><rect x="2" y="20.7" width="36" height="4.6" fill="rgba(255,209,102,.13)"/><rect x="2" y="31.9" width="36" height="4.6" fill="rgba(255,209,102,.13)"/>'),
  'cruz': FieldDef('CRUZ', '<rect x="16.5" y="2" width="7" height="42" fill="rgba(255,209,102,.14)"/><rect x="2" y="17.5" width="36" height="7" fill="rgba(255,209,102,.14)"/>'),
  'losanje': FieldDef('LOSANJE', '<g fill="rgba(255,209,102,.15)"><path d="M20 10.5l8.2 8.2L20 26.9l-8.2-8.2Z"/><path d="M20 29.5l5.6 5.6L20 40.7l-5.6-5.6Z" opacity=".7"/></g>'),
};

class EdgeDef {
  final String nm, a, b;
  const EdgeDef(this.nm, [this.a = '', this.b = '']);
}

const kShieldEdges = <String, EdgeDef>{
  'casa': EdgeDef('LA CASA'),
  'oro': EdgeDef('ORO VIEJO', '#FFE9B8', '#C9932A'),
  'bronce': EdgeDef('BRONCE', '#F0C08A', '#8A5426'),
  'plata': EdgeDef('PLATA', '#F4F6F8', '#8E97A3'),
  'obsidiana': EdgeDef('OBSIDIANA', '#6B5643', '#171009'),
  'cobre': EdgeDef('COBRE', '#E8956A', '#9C4E22'),
};

class CrestT {
  final String nm;
  final String Function(String c) pat;
  const CrestT(this.nm, this.pat);
}

String _crownPat(String c) =>
    '<path d="M12.5 .8 L14.3 -5.2 L17.7 -1.5 L20 -6.4 L22.3 -1.5 L25.7 -5.2 L27.5 .8 Z" fill="$c"/><rect x="12.5" y=".8" width="15" height="1.8" rx=".9" fill="$c"/><circle cx="14.3" cy="-5.6" r=".9" fill="$c" opacity=".8"/><circle cx="20" cy="-6.9" r=".9" fill="$c" opacity=".8"/><circle cx="25.7" cy="-5.6" r=".9" fill="$c" opacity=".8"/>';
String _starPat(String c) =>
    '<path d="M20 -9.6l1.7 3.4 3.8.55-2.75 2.68.65 3.77L20 -.98l-3.4 1.79.65-3.77L14.5 -5.65l3.8-.55z" fill="$c"/>';
String _flamePat(String c) =>
    '<path d="M20 -9.4C17.6 -6.2 16.4 -4.3 16.4 -2.6A3.6 3.6 0 0 0 23.6 -2.6C23.6 -4.3 22.4 -6.2 20 -9.4Z" fill="$c"/><path d="M20 -4.6C19 -3.3 18.5 -2.5 18.5 -1.7A1.5 1.5 0 0 0 21.5 -1.7C21.5 -2.5 21 -3.3 20 -4.6Z" fill="#FFF3D9"/>';
String _plumePat(String c) =>
    '<path d="M14.6 -1.4C16.6 -6.8 22.4 -9.2 26.6 -8.8C26 -4.8 22 -1.2 16.6 -.4Z" fill="$c"/><path d="M16 -1.2C19 -3.2 22.6 -5.4 25.4 -8" stroke="#241300" stroke-width=".7" stroke-linecap="round" opacity=".45" fill="none"/><path d="M13.6 -.6l-1.6 1.6" stroke="$c" stroke-width="1.4" stroke-linecap="round"/>';

String _nadaPat(String c) => '';

final kShieldCrests = <String, CrestT>{
  'nada': CrestT('NADA', _nadaPat),
  'corona': CrestT('CORONA', _crownPat),
  'estrella': CrestT('ESTRELLA', _starPat),
  'llama': CrestT('LLAMA', _flamePat),
  'pluma': CrestT('PLUMA', _plumePat),
};

int _uid = 0;

/// crestSVG — firma EXACTA del canon: (k, s, shape, verified, tint, img,
/// div, filo, timbre) → SVG string.
String crestSvg(String k, double s, String shape, bool verified,
    [String? tint, String? img, String? div, String? filo, String? timbre]) {
  final c = kCrestLib[k] ?? kCrestLib['rayo']!;
  final sh = kShieldShapes[shape] ?? kShieldShapes['clasico']!;
  final t = tint != null ? kShieldTints[tint] : null;
  final bg = t != null ? t.bg : c.bg;
  final st = t != null ? t.st : c.st;
  String edgeStroke = st, edgeDefs = '', innerLine = '';
  final e = filo != null ? kShieldEdges[filo] : null;
  if (e != null && filo != 'casa') {
    final eid = 'crE${_uid++}';
    edgeDefs = '<defs><linearGradient id="$eid" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0%" stop-color="${e.a}"/><stop offset="50%" stop-color="${e.b}"/>'
        '<stop offset="100%" stop-color="${e.a}"/></linearGradient></defs>';
    edgeStroke = 'url(#$eid)';
    innerLine =
        '<path d="${sh.inn}" fill="none" stroke="${e.a}" stroke-width=".7" opacity=".45"/>';
  }
  final seal = verified
      ? '<circle cx="31.5" cy="38" r="6.2" fill="#241300" stroke="#FFD166" stroke-width="1.5"/>'
          '<path d="M28.8 38 l1.9 2.1 3.5 -3.9" stroke="#FFD166" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" fill="none"/>'
      : '';
  var field = '';
  final fd = div != null ? (kShieldFields[div] ?? kShieldFields['liso']!) : kShieldFields['liso']!;
  if (fd.pat.isNotEmpty) {
    final fid = 'crD${_uid++}';
    field = '<defs><clipPath id="$fid"><path d="${sh.inn}"/></clipPath></defs>'
        '<g clip-path="url(#$fid)">${fd.pat}</g>';
  }
  String core;
  if (img != null) {
    final cid = 'crF${_uid++}';
    core = edgeDefs + '<defs><clipPath id="$cid"><path d="${sh.out}"/></clipPath></defs>'
        '<path d="${sh.out}" fill="$bg"/>'
        '<image href="$img" x="0" y="0" width="40" height="46" preserveAspectRatio="xMidYMid slice" clip-path="url(#$cid)"/>'
        '<path d="${sh.inn}" fill="rgba(0,0,0,.38)"/>' +
        field + c.motif + innerLine +
        '<path d="${sh.out}" fill="none" stroke="$edgeStroke" stroke-width="1.9" stroke-linejoin="round"/>';
  } else {
    core = edgeDefs +
        '<path d="${sh.out}" fill="$bg" stroke="$edgeStroke" stroke-width="${e != null && filo != 'casa' ? 1.9 : 1.6}" stroke-linejoin="round"/>' +
        '<path d="${sh.inn}" fill="rgba(0,0,0,.30)"/>' +
        field + c.motif + innerLine;
  }
  final tm = (timbre != null && timbre != 'nada') ? kShieldCrests[timbre] : null;
  String head = '';
  if (tm != null) {
    final col = (e != null && filo != 'casa') ? e.a : '#FFD166';
    head = tm.pat(col);
  }
  final vb = tm != null ? '0 -10 40 56' : '0 0 40 46';
  final h = (tm != null ? (s * 1.4) : (s * 1.15)).round();
  return '<svg width="${s.round()}" height="$h" viewBox="$vb" fill="none">' +
      core + head + seal + '</svg>';
}

/// Widget escudo del canon a tamaño px exacto.
class Crest extends StatelessWidget {
  final String motif;
  final double s;
  final String? shape;
  final bool verified;
  final String? tint, img, div, filo, timbre;
  const Crest(this.motif, this.s,
      {super.key, this.shape, this.verified = false, this.tint, this.img, this.div, this.filo, this.timbre});

  @override
  Widget build(BuildContext context) {
    final svg = crestSvg(motif, s, shape ?? 'clasico', verified, tint, img, div, filo, timbre);
    final tm = (timbre != null && timbre != 'nada');
    final h = (tm ? s * 1.4 : s * 1.15);
    return SvgPicture.string(svg, width: s, height: h);
  }
}

/// v4.2 · EL GLOW CON FORMA: el canon viste el escudo con
/// filter:drop-shadow(...) — la sombra SIGUE LA SILUETA del SVG, no un
/// rectángulo. Un BoxShadow rectangular se cuela por el interior
/// semitransparente del escudo (el «cuadrado marrón»). Aquí el glow es
/// una COPIA del SVG tintada, difuminada y desplazada: la misma
/// silueta que el feDropShadow del canon.
class CrestGlow extends StatelessWidget {
  final Widget child;
  final Color color;
  final double opacity;
  final Offset offset;
  final double sigma;
  const CrestGlow({
    super.key,
    required this.child,
    this.color = FColors.flame,
    this.opacity = .30,
    this.offset = const Offset(0, 5),
    this.sigma = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(clipBehavior: Clip.none, children: [
      Transform.translate(
        offset: offset,
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
          child: Opacity(
            opacity: opacity,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              child: child,
            ),
          ),
        ),
      ),
      child,
    ]);
  }
}
