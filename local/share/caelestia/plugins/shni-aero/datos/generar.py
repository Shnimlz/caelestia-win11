#!/usr/bin/env python3
"""Rehace emojis.json con los nombres en español que trae GTK 4 (datos CLDR de Unicode)."""
import json
import sys
from pathlib import Path

import gi

gi.require_version("Gio", "2.0")
from gi.repository import Gio, GLib

TONO = "\ue000"  # hueco para el tono de piel
SIN_COLOR = {0x261D, 0x26F9, 0x270C, 0x270D, 0x1F3CB, 0x1F3CC, 0x1F574, 0x1F575, 0x1F590}
GRUPOS = [
    (0, "Caras y emociones", "😀"), (1, "Personas", "👋"), (3, "Animales y naturaleza", "🐻"),
    (4, "Comida y bebida", "🍔"), (5, "Viajes y lugares", "🚗"), (6, "Actividades", "⚽"),
    (7, "Objetos", "💡"), (8, "Símbolos", "💕"), (9, "Banderas", "🏁"),
]

idioma = sys.argv[1] if len(sys.argv) > 1 else "es"
recurso = Gio.Resource.load(f"/usr/share/gtk-4.0/emoji/{idioma}.gresource")
datos = recurso.lookup_data(f"/org/gtk/libgtk/emoji/{idioma}.data", 0)
tabla = GLib.Variant.new_from_bytes(GLib.VariantType("a(aussasasu)"), datos, False).unpack()

grupos = {g: [] for g, _, _ in GRUPOS}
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
    fila = [base, nombre[0].upper() + nombre[1:], palabras]
    grupos[grupo].append(fila + [plantilla] if TONO in plantilla else fila)

salida = [{"nombre": n, "icono": i, "emojis": grupos[g]} for g, n, i in GRUPOS]
destino = Path(__file__).with_name("emojis.json")
destino.write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(sum(len(g["emojis"]) for g in salida), "emojis,", destino.stat().st_size // 1024, "KB")
