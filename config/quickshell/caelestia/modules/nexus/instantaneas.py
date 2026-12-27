#!/usr/bin/env python3
"""Puntos de restauración (snapper sobre Btrfs) para Configuración.

Corre como root (pkexec) mientras la página está abierta, así que la contraseña se pide una vez, como el
aviso de Windows al abrir «Protección del sistema». Lee órdenes de la entrada, una por línea en JSON, y se
acaba al cerrarse. No ejecuta nada que no esté en ORDENES.
"""
import json
import os
import re
import subprocess
import sys

AJUSTES = {"NUMBER_LIMIT": r"\d{1,3}(-\d{1,3})?", "NUMBER_LIMIT_IMPORTANT": r"\d{1,3}(-\d{1,3})?", "NUMBER_CLEANUP": "yes|no",
           "TIMELINE_CREATE": "yes|no", "TIMELINE_CLEANUP": "yes|no", "TIMELINE_LIMIT_HOURLY": r"\d{1,3}", "TIMELINE_LIMIT_DAILY": r"\d{1,3}",
           "TIMELINE_LIMIT_WEEKLY": r"\d{1,3}", "TIMELINE_LIMIT_MONTHLY": r"\d{1,3}", "SPACE_LIMIT": r"0?\.\d{1,2}|1", "FREE_LIMIT": r"0?\.\d{1,2}|1"}


class Fallo(Exception):
    pass


def orden(*args, t=600):
    r = subprocess.run(args, capture_output=True, text=True, errors="replace", timeout=t, env={"PATH": "/usr/bin", "LC_ALL": "C.UTF-8", **{k: v for k, v in os.environ.items() if k.startswith("CAELESTIA_")}})
    if r.returncode:
        raise Fallo((r.stderr or r.stdout).strip()[-600:])
    return r.stdout


def snapper(conf, *args, **kw):
    if not re.fullmatch(r"[\w.-]{1,64}", conf):
        raise Fallo("configuración no válida")
    return orden("snapper", "-c", conf, *args, **kw)


def numero(n):
    if not isinstance(n, int) or isinstance(n, bool) or n < 1:
        raise Fallo("número no válido")
    return n


def carpeta(conf, n):  # raíz de una instantánea; 0 es el sistema de ahora
    base = ajustes({"conf": conf})["SUBVOLUME"]
    return base if n == 0 else os.path.join(base, ".snapshots", str(n), "snapshot")


def configs(_):
    d = json.loads(orden("snapper", "--machine-readable", "json", "list-configs"))
    return [{"conf": c["config"], "ruta": c["subvolume"]} for c in d["configs"]]


def listar(p):
    d = json.loads(snapper(p["conf"], "--machine-readable", "json", "list", "--columns",
                           "number,default,active,type,pre-number,date,user,used-space,cleanup,description,userdata"))
    salida = []
    for s in d[p["conf"]]:
        if s["number"] == 0:
            continue
        nucleos = os.path.join(carpeta(p["conf"], s["number"]), "usr/lib/modules")
        salida.append({"n": s["number"], "tipo": s["type"], "previa": s.get("pre-number") or 0, "fecha": s["date"], "usuario": s.get("user", ""),
                       "ocupa": s.get("used-space") or 0, "conservar": not s.get("cleanup"), "limpieza": s.get("cleanup", ""),
                       "descripcion": s.get("description", ""), "importante": (s.get("userdata") or {}).get("important") == "yes",
                       "enUso": bool(s.get("active")) or bool(s.get("default")),
                       "kernels": kernels(nucleos)})
    return {"puntos": salida, "kernels": kernels(os.path.join(carpeta(p["conf"], 0), "usr/lib/modules")), "arrancado": arrancado(), "ajustes": ajustes(p)}


def arrancado():  # número del punto desde el que se arrancó, o 0
    m = re.search(r"rootflags=\S*subvol=\S*?/(\d+)/snapshot", open("/proc/cmdline").read())
    return int(m[1]) if m else 0


def kernels(d):
    try:
        return sorted(x for x in os.listdir(d) if os.path.exists(os.path.join(d, x, "vmlinuz")))
    except OSError:
        return []


def paquetes(raiz):
    salida = {}
    try:
        for x in os.listdir(os.path.join(raiz, "var/lib/pacman/local")):
            m = re.fullmatch(r"(.+)-([^-]+-[^-]+)", x)
            if m:
                salida[m[1]] = m[2]
    except OSError:
        pass
    return salida


def cambios(p):
    """Qué cambiaría al volver al punto: programas afectados y archivos."""
    n, conf = numero(p["n"]), p["conf"]
    ahora, antes = paquetes(carpeta(conf, 0)), paquetes(carpeta(conf, n))
    lista = [{"name": x, "ahora": ahora.get(x, ""), "despues": antes.get(x, "")} for x in sorted(ahora.keys() | antes.keys()) if ahora.get(x) != antes.get(x)]
    archivos = [x.split(" ", 1) for x in snapper(conf, "status", f"{n}..0").splitlines() if " " in x]
    propios = [r for _, r in archivos if r.startswith("/etc/")]
    return {"n": n, "paquetes": lista, "archivos": len(archivos), "etc": propios[:200],
            "kernel": kernels(os.path.join(carpeta(conf, n), "usr/lib/modules")) != kernels(os.path.join(carpeta(conf, 0), "usr/lib/modules"))}


def crear(p):
    args = ["create", "--print-number", "-d", str(p.get("descripcion") or "")[:200]]
    if not p.get("conservar"):
        args += ["-c", "number"]
    return {"n": int(snapper(p["conf"], *args))}


def modificar(p):
    snapper(p["conf"], "modify", "-d", str(p.get("descripcion") or "")[:200], "-c", "" if p.get("conservar") else "number", str(numero(p["n"])))


def borrar(p):
    en_uso = {s["n"] for s in listar(p)["puntos"] if s["enUso"]} | {arrancado()}
    ns = [numero(n) for n in p["ns"]]
    if en_uso & set(ns):
        raise Fallo("en-uso")
    snapper(p["conf"], "delete", "--sync", *map(str, ns))


def restaurar(p):
    n, conf = numero(p["n"]), p["conf"]
    if arrancado():
        raise Fallo("arrancado")
    if os.path.exists(os.path.join(carpeta(conf, 0), "var/lib/pacman/db.lck")):
        raise Fallo("pacman")
    # El kernel vive fuera de Btrfs (/boot): si es otro, sus módulos y él no casarían y no arrancaría
    if cambios(p)["kernel"]:
        raise Fallo("kernel")
    previa = int(snapper(conf, "create", "-t", "pre", "--print-number", "-c", "number", "-u", "important=yes", "-d", f"Antes de restaurar el punto {n}"))
    try:
        snapper(conf, "undochange", f"{n}..0", t=1800)
    finally:
        snapper(conf, "create", "-t", "post", "--pre-number", str(previa), "-c", "number", "-u", "important=yes", "-d", f"Restaurado el punto {n}")
    subprocess.run(["systemctl", "daemon-reload"], capture_output=True)
    quedan = [x for x in snapper(conf, "status", f"{n}..0").splitlines() if not re.search(r" /(var|run|tmp)/", x)]
    return {"previa": previa, "quedan": len(quedan)}


def ajustes(p):
    s = snapper(p["conf"], "--machine-readable", "json", "get-config")
    return json.loads(s)


def ajustar(p):
    k, v = p["clave"], str(p["valor"])
    if k not in AJUSTES or not re.fullmatch(AJUSTES[k], v):
        raise Fallo("ajuste no válido")
    snapper(p["conf"], "set-config", f"{k}={v}")
    if k == "TIMELINE_CREATE" and v == "yes":
        orden("systemctl", "enable", "--now", "snapper-timeline.timer", "snapper-cleanup.timer")


ORDENES = {f.__name__: f for f in (configs, listar, cambios, crear, modificar, borrar, restaurar, ajustes, ajustar)}

if __name__ == "__main__":
    if os.geteuid() and not os.environ.get("CAELESTIA_PRUEBAS"):
        sys.exit("hace falta ser root")
    for linea in sys.stdin:
        r = {"ok": True}
        try:
            p = json.loads(linea)
            r["id"] = p.get("id")
            r["que"] = p["que"]
            r["datos"] = ORDENES[p["que"]](p)
        except Fallo as e:
            r.update(ok=False, error=str(e))
        except Exception as e:  # una orden mal hecha no debe cerrar la sesión de administrador
            r.update(ok=False, error=f"{type(e).__name__}: {e}")
        print(json.dumps(r, ensure_ascii=False), flush=True)
