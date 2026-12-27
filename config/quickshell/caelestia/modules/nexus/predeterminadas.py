#!/usr/bin/env python3
"""Aplicaciones predeterminadas por tipo de archivo, para Configuración (JSON). Escribe ~/.config/mimeapps.list.

  predeterminadas.py lista                    qué abre cada categoría
  predeterminadas.py tipos                    extensiones conocidas y con qué se abren
  predeterminadas.py apps <tipo>…             las que dicen saber abrir esos tipos
  predeterminadas.py poner <app.desktop> <tipo>…
  predeterminadas.py restablecer              olvida lo elegido (deja una copia al lado)
"""
import json
import os
import shutil
import sys
import time

from gi.repository import Gio

CATEGORIAS = {
    "navegador": ["x-scheme-handler/https", "x-scheme-handler/http", "text/html", "application/xhtml+xml"],
    "carpetas": ["inode/directory"],
    "correo": ["x-scheme-handler/mailto"],
    "fotos": ["image/png", "image/jpeg", "image/webp", "image/gif", "image/bmp", "image/tiff", "image/avif", "image/heif", "image/jxl", "image/svg+xml"],
    "video": ["video/mp4", "video/x-matroska", "video/webm", "video/quicktime", "video/x-msvideo", "video/mpeg", "video/x-ms-wmv", "video/x-flv"],
    "musica": ["audio/mpeg", "audio/flac", "audio/x-wav", "audio/ogg", "audio/mp4", "audio/x-opus+ogg", "audio/aac", "audio/x-ms-wma"],
    "pdf": ["application/pdf"],
    "documentos": ["application/vnd.openxmlformats-officedocument.wordprocessingml.document", "application/msword", "application/vnd.oasis.opendocument.text", "application/rtf"],
    "hojas": ["application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "application/vnd.ms-excel", "application/vnd.oasis.opendocument.spreadsheet", "text/csv"],
    "presentaciones": ["application/vnd.openxmlformats-officedocument.presentationml.presentation", "application/vnd.ms-powerpoint", "application/vnd.oasis.opendocument.presentation"],
    "texto": ["text/plain", "text/markdown", "application/json", "application/xml", "text/x-log"],
    "comprimidos": ["application/zip", "application/x-7z-compressed", "application/vnd.rar", "application/x-tar", "application/x-compressed-tar", "application/x-xz-compressed-tar", "application/x-zstd-compressed-tar"],
    "torrents": ["application/x-bittorrent", "x-scheme-handler/magnet"],
}


def ficha(app):
    return {"id": app.get_id() or "", "nombre": app.get_display_name(), "icono": app.get_icon().to_string() if app.get_icon() else ""} if app else None


def lista():
    return {c: ficha(Gio.AppInfo.get_default_for_type(t[0], False)) for c, t in CATEGORIAS.items()}


def tipos():
    # globs2: peso:tipo:patrón. Solo «*.ext» sencillos; la primera extensión de cada tipo es la habitual
    ext = {}
    for d in reversed(["/usr/share", os.path.expanduser("~/.local/share")]):
        try:
            for linea in open(f"{d}/mime/globs2", encoding="utf-8"):
                p = linea.strip().split(":")
                if len(p) >= 3 and p[2].startswith("*.") and p[2][2:].replace("-", "").isalnum() and p[2].islower():
                    ext.setdefault(p[1], [])
                    if p[2][1:] not in ext[p[1]]:
                        ext[p[1]].append(p[2][1:])
        except OSError:
            pass
    salida = []
    for mime, e in ext.items():
        app = Gio.AppInfo.get_default_for_type(mime, False)
        if app or any(mime in t for t in CATEGORIAS.values()):
            salida.append({"ext": e[:4], "mime": mime, "nombre": Gio.content_type_get_description(mime), "app": ficha(app)})
    return sorted(salida, key=lambda t: t["ext"][0])


def apps(mimes):
    vistas = {}
    for m in mimes:
        for a in Gio.AppInfo.get_recommended_for_type(m):
            if a.get_id():
                vistas.setdefault(a.get_id(), ficha(a))
    return list(vistas.values())


def poner(app, mimes):
    a = Gio.DesktopAppInfo.new(app)
    if not a:
        sys.exit(f"no existe {app}")
    for m in mimes:
        a.set_as_default_for_type(m)
    return {"ok": True}


def restablecer():
    f = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "mimeapps.list")
    if os.path.exists(f):
        shutil.move(f, f"{f}.{time.strftime('%F-%H%M%S')}")
    return {"ok": True}


if __name__ == "__main__":
    que, *a = sys.argv[1:] or [""]
    if que == "lista":
        r = lista()
    elif que == "tipos":
        r = tipos()
    elif que == "apps":
        r = apps(a)
    elif que == "poner" and len(a) > 1:
        # Una categoría («fotos») vale por todos sus tipos
        r = poner(a[0], [m for x in a[1:] for m in CATEGORIAS.get(x, [x])])
    elif que == "restablecer":
        r = restablecer()
    else:
        sys.exit(__doc__)
    json.dump(r, sys.stdout, ensure_ascii=False)
