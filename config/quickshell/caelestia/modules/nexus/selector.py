#!/usr/bin/env python3
"""El cuadro de «Abrir» y «Guardar como» de los programas, con el aspecto de Windows 11.

Es un backend de xdg-desktop-portal (org.freedesktop.impl.portal.FileChooser). Escribe lo que pide cada
programa en un archivo, avisa al shell para que lo enseñe y devuelve la respuesta. Si el shell no contesta,
pasa la petición al cuadro de GTK: ningún programa se queda sin poder abrir archivos.

  selector.py estado | activar | desactivar     (JSON)
  selector.py servir                            lo arranca D-Bus
"""
import json
import os
import re
import subprocess
import sys
from pathlib import Path

from gi.repository import Gio, GLib

NOMBRE = "org.freedesktop.impl.portal.desktop.caelestia"
GTK = "org.freedesktop.impl.portal.desktop.gtk"
RUTA = "/org/freedesktop/portal/desktop"
IFAZ = "org.freedesktop.impl.portal.FileChooser"
DATOS = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share")
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
CONF = CONFIG / "xdg-desktop-portal/hyprland-portals.conf"
PORTAL = DATOS / "xdg-desktop-portal/portals/caelestia.portal"
SERVICIO = DATOS / f"dbus-1/services/{NOMBRE}.service"
MIO = "# Lo escribe Configuración (Cuadros de abrir y guardar de Windows 11)\n"
COLA = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}") / "caelestia-selector"

XML = """<node><interface name="org.freedesktop.impl.portal.FileChooser">
%s<property name="version" type="u" access="read"/></interface></node>""" % "".join(
    f'<method name="{m}"><arg type="o" name="handle" direction="in"/><arg type="s" name="app_id" direction="in"/><arg type="s" name="parent_window" direction="in"/>'
    '<arg type="s" name="title" direction="in"/><arg type="a{sv}" name="options" direction="in"/><arg type="u" name="response" direction="out"/><arg type="a{sv}" name="results" direction="out"/></method>'
    for m in ("OpenFile", "SaveFile", "SaveFiles"))
PETICION = '<node><interface name="org.freedesktop.impl.portal.Request"><method name="Close"/></interface></node>'


def ruta(ay):
    return os.fsdecode(bytes(ay).rstrip(b"\0"))


def globs(filtro):
    """Los patrones de un filtro; los tipos MIME se traducen a sus extensiones."""
    global MIMES
    out = []
    for clase, valor in filtro[1]:
        if clase == 0:
            # GTK manda «*.[pP][nN][gG]»; aquí ya no se distinguen mayúsculas
            out.append(re.sub(r"\[(.)(.)\]", lambda m: m[1].lower() if m[1].lower() == m[2].lower() else m[0], valor))
            continue
        if MIMES is None:
            MIMES = []
            for linea in open("/usr/share/mime/globs2", encoding="utf-8"):
                p = linea.strip().split(":")
                if len(p) >= 3 and not linea.startswith("#"):
                    MIMES.append((p[1], p[2]))
        patron = re.compile(re.escape(valor).replace(r"\*", ".*"))
        out += [g for m, g in MIMES if patron.fullmatch(m)]
        if valor == "application/octet-stream":
            out.append("*")
    return list(dict.fromkeys(out)) or ["*"]  # en su orden: al guardar, la primera extensión es la que se pone


MIMES = None


class Peticion:
    def __init__(self, bus, metodo, params, inv):
        handle, app, _padre, titulo, op = params.unpack()
        self.bus, self.inv, self.params, self.metodo = bus, inv, params, metodo
        self.op = op
        self.id = re.sub(r"\W", "_", handle)[-80:]
        self.pide, self.da = COLA / f"{self.id}.json", COLA / f"{self.id}.respuesta"
        self.filtros = op.get("filters", [])
        actual = op.get("current_filter")
        if actual and actual not in self.filtros:
            self.filtros = [*self.filtros, actual]
        carpeta = ruta(op["current_folder"]) if op.get("current_folder") else ""
        nombre = op.get("current_name", "")
        if op.get("current_file"):
            carpeta, nombre = os.path.split(ruta(op["current_file"]))
        datos = {"id": self.id, "modo": {"OpenFile": "abrir", "SaveFile": "guardar", "SaveFiles": "carpeta"}[metodo], "titulo": titulo, "app": app,
                 "aceptar": op.get("accept_label", "").replace("_", ""), "varios": op.get("multiple", False), "carpetas": op.get("directory", False) or metodo == "SaveFiles",
                 "carpeta": carpeta if os.path.isdir(carpeta) else "", "nombre": nombre,
                 "filtros": [{"nombre": f[0], "globs": globs(f)} for f in self.filtros], "filtro": self.filtros.index(actual) if actual else 0,
                 "opciones": [{"id": c[0], "texto": c[1], "valores": [{"value": v[0], "text": v[1]} for v in c[2]], "valor": c[3]} for c in op.get("choices", [])]}
        COLA.mkdir(mode=0o700, exist_ok=True)
        self.da.unlink(missing_ok=True)
        self.pide.write_text(json.dumps(datos, ensure_ascii=False))
        nodo = Gio.DBusNodeInfo.new_for_xml(PETICION)
        self.objeto = bus.register_object(handle, nodo.interfaces[0], self.cierra, None, None)
        self.vigila = Gio.File.new_for_path(str(self.da)).monitor_file(Gio.FileMonitorFlags.NONE, None)
        self.vigila.connect("changed", self.llega)
        if not self.avisa("elegir", str(self.pide)):
            self.a_gtk()

    def avisa(self, *args):
        try:
            return subprocess.run(["qs", "-c", "caelestia", "ipc", "call", "win11", *args], capture_output=True, timeout=4).returncode == 0
        except (OSError, subprocess.TimeoutExpired):
            return False

    def cierra(self, *a):  # el programa se arrepintió o se cerró
        self.avisa("elegirCancela", self.id)
        if len(a) > 6:
            a[6].return_value(None)
        self.termina(2, {})

    def llega(self, _m, _f, _o, evento):
        if self.inv is None or evento not in (Gio.FileMonitorEvent.CHANGES_DONE_HINT, Gio.FileMonitorEvent.CREATED, Gio.FileMonitorEvent.RENAMED):
            return
        try:
            r = json.loads(self.da.read_text())
        except (OSError, ValueError):
            return  # aún se está escribiendo
        if not r.get("rutas"):
            return self.termina(1, {})
        rutas = r["rutas"]
        if self.metodo == "SaveFiles":
            rutas = [os.path.join(rutas[0], os.path.basename(ruta(f))) for f in self.op.get("files", [])]
        res = {"uris": GLib.Variant("as", [Gio.File.new_for_path(p).get_uri() for p in rutas]),
               "choices": GLib.Variant("a(ss)", [(k, v) for k, v in r.get("opciones", {}).items()])}
        if self.metodo == "OpenFile":
            res["writable"] = GLib.Variant("b", True)
        if self.filtros and 0 <= r.get("filtro", -1) < len(self.filtros):
            res["current_filter"] = GLib.Variant("(sa(us))", self.filtros[r["filtro"]])
        self.termina(0, res)

    def termina(self, codigo, res):
        if self.inv is None:
            return
        inv, self.inv = self.inv, None
        self.vigila.cancel()
        self.bus.unregister_object(self.objeto)
        for f in (self.pide, self.da):
            f.unlink(missing_ok=True)
        inv.return_value(GLib.Variant("(ua{sv})", (codigo, res)))

    def a_gtk(self):
        # Se devuelve tal cual lo que conteste
        def fin(bus, tarea):
            inv, self.inv = self.inv, None
            self.vigila.cancel()
            self.bus.unregister_object(self.objeto)
            self.pide.unlink(missing_ok=True)
            try:
                inv.return_value(bus.call_finish(tarea))
            except GLib.Error as e:
                inv.return_gerror(e)
        self.bus.call(GTK, RUTA, IFAZ, self.metodo, self.params, GLib.VariantType("(ua{sv})"), Gio.DBusCallFlags.NONE, 2 ** 31 - 1, None, fin)


def servir():
    bucle, vivas = GLib.MainLoop(), []

    def llama(bus, _quien, _ruta, _ifaz, metodo, params, inv):
        try:
            vivas[:] = [p for p in vivas if p.inv is not None]
            vivas.append(Peticion(bus, metodo, params, inv))
        except Exception as e:  # antes un error que dejar colgado al programa
            print("selector:", e, file=sys.stderr)
            inv.return_value(GLib.Variant("(ua{sv})", (2, {})))

    def bus_listo(bus, _n):
        bus.register_object(RUTA, Gio.DBusNodeInfo.new_for_xml(XML).interfaces[0], llama, lambda *_: GLib.Variant("u", 4), None)

    Gio.bus_own_name(Gio.BusType.SESSION, NOMBRE, Gio.BusNameOwnerFlags.REPLACE, bus_listo, None, lambda *_: bucle.quit())
    bucle.run()


def estado():
    return {"activo": PORTAL.exists() and CONF.exists() and "caelestia" in CONF.read_text(), "ajeno": CONF.exists() and not CONF.read_text().startswith(MIO)}


def activar():
    for f, texto in ((PORTAL, f"[portal]\nDBusName={NOMBRE}\nInterfaces={IFAZ};\n"),
                     (SERVICIO, f"[D-BUS Service]\nName={NOMBRE}\nExec=/usr/bin/python3 {Path(__file__).resolve()} servir\n")):
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(texto)
    CONF.parent.mkdir(parents=True, exist_ok=True)
    viejo = CONF.read_text() if CONF.exists() else ""
    if viejo and not viejo.startswith(MIO):  # preferencias que ya tenías: se añade una línea y se guarda copia
        CONF.with_suffix(".conf.anterior").write_text(viejo)
        viejo = re.sub(rf"(?m)^{re.escape(IFAZ)}=.*\n?", "", viejo)
        CONF.write_text(re.sub(r"(?m)^\[preferred\]\s*$", f"[preferred]\n{IFAZ}=caelestia;gtk", viejo, count=1))
    else:
        CONF.write_text(f"{MIO}[preferred]\ndefault=hyprland;gtk\n{IFAZ}=caelestia;gtk\n")
    reinicia()


def desactivar():
    antes = CONF.with_suffix(".conf.anterior")
    if antes.exists():
        antes.replace(CONF)
    else:
        CONF.unlink(missing_ok=True)
    PORTAL.unlink(missing_ok=True)
    SERVICIO.unlink(missing_ok=True)
    reinicia()


def reinicia():  # el portal solo lee sus preferencias al arrancar
    subprocess.run(["busctl", "--user", "call", "org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus", "ReloadConfig"], capture_output=True)
    subprocess.run(["systemctl", "--user", "try-restart", "xdg-desktop-portal.service"], capture_output=True, timeout=20)


if __name__ == "__main__":
    que = sys.argv[1] if len(sys.argv) > 1 else ""
    if que == "servir":
        servir()
    elif que in ("estado", "activar", "desactivar"):
        if que != "estado":
            globals()[que]()
        json.dump(estado(), sys.stdout)
    else:
        sys.exit(__doc__)
