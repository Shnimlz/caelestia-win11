#!/usr/bin/env python3
"""Rehace emojis.json con los nombres en español e inglés que trae GTK 4 (datos CLDR de Unicode)."""
import json
import sys
from pathlib import Path

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

TONO = "\ue000"  # hueco para el tono de piel
SIN_COLOR = {0x261D, 0x26F9, 0x270C, 0x270D, 0x1F3CB, 0x1F3CC, 0x1F574, 0x1F575, 0x1F590}
GRUPOS = [
    (0, "Caras y emociones", "Smileys & emotion", "😀"), (1, "Personas", "People", "👋"), (3, "Animales y naturaleza", "Animals & nature", "🐻"),
    (4, "Comida y bebida", "Food & drink", "🍔"), (5, "Viajes y lugares", "Travel & places", "🚗"), (6, "Actividades", "Activities", "⚽"),
    (7, "Objetos", "Objects", "💡"), (8, "Símbolos", "Symbols", "💕"), (9, "Banderas", "Flags", "🏁"),
]

idioma = sys.argv[1] if len(sys.argv) > 1 else "es"
recurso = Gio.Resource.load(f"/usr/share/gtk-4.0/emoji/{idioma}.gresource")
datos = recurso.lookup_data(f"/org/gtk/libgtk/emoji/{idioma}.data", 0)
tabla = GLib.Variant.new_from_bytes(GLib.VariantType("a(aussasasu)"), datos, False).unpack()

grupos = {g: [] for g, *_ in GRUPOS}
for codigos, ingles, nombre, claves_en, claves, grupo in tabla:
    if grupo not in grupos:
        continue
    base = plantilla = ""
    for i, c in enumerate(codigos):
        if c not in (0, 0x1F3FB):
            base += chr(c)
            plantilla += chr(c)
        else:
            base += "\ufe0f" if codigos[i - 1] in SIN_COLOR else ""
            plantilla += TONO
    nombre = nombre or ingles
    palabras = " ".join(dict.fromkeys([*claves, ingles, *claves_en]))
    # emoji, nombre, palabras para buscar, plantilla del tono de piel (o vacío) y nombre en inglés
    grupos[grupo].append([base, nombre[0].upper() + nombre[1:], palabras, plantilla if TONO in plantilla else "", ingles[0].upper() + ingles[1:]])

salida = [{"nombre": n, "en": e, "icono": i, "emojis": grupos[g]} for g, n, e, i in GRUPOS]
destino = Path(__file__).with_name("emojis.json")
destino.write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(sum(len(g["emojis"]) for g in salida), "emojis,", destino.stat().st_size // 1024, "KB")
