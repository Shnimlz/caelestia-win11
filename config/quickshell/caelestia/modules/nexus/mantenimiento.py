#!/usr/bin/env python3
"""Datos de mantenimiento para Configuración, en JSON. No cambia nada y no necesita permisos.

  mantenimiento.py firmware [refrescar]   dispositivos con firmware y sus actualizaciones (fwupd)
  mantenimiento.py pacnew                 archivos de configuración nuevos, con sus diferencias
  mantenimiento.py versiones              paquetes que guardan otra versión en la caché
  mantenimiento.py unidad <nombre> <sistema|usuario>   último registro de un servicio
"""
import functools
import glob
import json
import os
import re
import subprocess
import sys


def orden(*args, **kw):
    try:
        return subprocess.run(args, capture_output=True, text=True, errors="replace", timeout=kw.pop("t", 60), **kw)
    except (OSError, subprocess.TimeoutExpired) as e:
        return subprocess.CompletedProcess(args, 127, "", str(e))


def fwupd(*args):
    r = orden("fwupdmgr", *args, "--json", env={**os.environ, "LC_ALL": "C"}, t=90)
    try:
        return json.loads(r.stdout or "{}")
    except ValueError:
        return {}


def texto(html):  # la descripción viene en AppStream: <p>, <ul>, <li>
    s = re.sub(r"<li>\s*", "• ", html or "")
    s = re.sub(r"</(p|li)>", "\n", s)
    return re.sub(r"\n{2,}", "\n", re.sub(r"<[^>]+>", "", s)).strip()


def firmware(refrescar=False):
    if orden("fwupdmgr", "--version").returncode == 127:
        return {"hay": False, "dispositivos": []}
    if refrescar:
        orden("fwupdmgr", "refresh", "--json", "--no-unreported-check", t=90)
    nuevas = {d.get("DeviceId"): (d.get("Releases") or [{}])[0] for d in fwupd("get-updates").get("Devices") or []}
    pendientes = {d.get("DeviceId") for d in fwupd("get-history").get("Devices") or [] if d.get("UpdateState") in (1, 4)}
    lista = []
    for d in fwupd("get-devices").get("Devices") or []:
        flags = d.get("Flags") or []
        if "updatable" not in flags and "updatable-hidden" not in flags:
            continue
        n = nuevas.get(d.get("DeviceId")) or {}
        lista.append({
            "id": d.get("DeviceId", ""), "nombre": d.get("Name") or d.get("Summary") or d.get("DeviceId", ""), "marca": d.get("Vendor") or "",
            "version": d.get("Version") or "", "resumen": d.get("Summary") or "",
            "nueva": n.get("Version") or "", "notas": texto(n.get("Description")), "urgencia": n.get("Urgency") or "",
            "size": n.get("Size") or 0, "corriente": "require-ac" in flags, "reinicio": d.get("DeviceId") in pendientes, "alReiniciar": "needs-reboot" in flags,
            "compatible": "supported" in flags})
    lista.sort(key=lambda d: (not d["nueva"], not d["reinicio"], d["nombre"].lower()))
    return {"hay": True, "dispositivos": lista}


def pacnew():
    salida = []
    for f in orden("pacdiff", "-o").stdout.split("\n"):
        m = re.fullmatch(r"(/etc/.+)\.(pacnew|pacsave|pacorig)", f.strip())
        if not m:
            continue
        actual, tipo = m.groups()
        e = {"nuevo": f, "archivo": actual, "tipo": tipo, "fecha": 0, "mas": 0, "menos": 0, "diferencias": "", "legible": True,
             "paquete": orden("pacman", "-Qqo", actual).stdout.strip()}
        try:
            e["fecha"] = os.stat(f).st_mtime
            for p in (f, actual):
                with open(p, "rb"):
                    pass
            lineas = orden("diff", "-u", actual, f).stdout.split("\n")[2:]
            e["mas"] = sum(x.startswith("+") for x in lineas)
            e["menos"] = sum(x.startswith("-") for x in lineas)
            e["diferencias"] = "\n".join(lineas[:400])
        except OSError:
            e["legible"] = False
        salida.append(e)
    return salida


def versiones():
    puestos = dict(x.split(" ", 1) for x in orden("pacman", "-Q").stdout.splitlines() if " " in x)
    cache = os.environ.get("XDG_CACHE_HOME") or os.path.expanduser("~/.cache")
    sitios = ["/var/cache/pacman/pkg", *glob.glob(f"{cache}/paru/clone/*"), *glob.glob(f"{cache}/yay/*")]
    grupos = {}
    for d in sitios:
        for f in glob.glob(f"{glob.escape(d)}/*.pkg.tar.zst"):
            m = re.fullmatch(r"(.+)-([^-]+-[^-]+)-(?:x86_64\w*|any)\.pkg\.tar\.zst", os.path.basename(f))
            if m and m[1] in puestos and m[2] != puestos[m[1]]:
                grupos.setdefault(m[1], {})[m[2]] = f

    @functools.cmp_to_key
    def reciente(a, b):
        return -int(orden("vercmp", a, b).stdout.strip() or 0)

    salida = []
    for nombre, otras in grupos.items():
        lista = []
        for v in sorted(otras, key=reciente):
            st = os.stat(otras[v])
            lista.append({"version": v, "archivo": otras[v], "size": st.st_size, "fecha": st.st_mtime,
                          "anterior": int(orden("vercmp", v, puestos[nombre]).stdout.strip() or 0) < 0})
        salida.append({"name": nombre, "instalada": puestos[nombre], "otras": lista})
    return sorted(salida, key=lambda p: p["name"])


def unidad(nombre, de):
    base = ["--user"] if de == "usuario" else []
    r = orden("journalctl", *base, "-b", "-u", nombre, "-n", "200", "--no-pager", "-o", "short-iso")
    e = dict(x.split("=", 1) for x in orden("systemctl", *base, "show", nombre, "-p", "Description,ActiveState,SubState,Result").stdout.splitlines() if "=" in x)
    return {"registro": r.stdout.strip() or r.stderr.strip(), "descripcion": e.get("Description", ""), "estado": e.get("ActiveState", ""), "motivo": e.get("Result", "")}


que = sys.argv[1] if len(sys.argv) > 1 else ""
if que == "firmware":
    r = firmware("refrescar" in sys.argv)
elif que == "pacnew":
    r = pacnew()
elif que == "versiones":
    r = versiones()
elif que == "unidad" and len(sys.argv) == 4:
    r = unidad(sys.argv[2], sys.argv[3])
else:
    sys.exit(__doc__)
json.dump(r, sys.stdout, ensure_ascii=False)
