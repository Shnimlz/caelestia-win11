#!/usr/bin/env python3
"""Programas de Windows (.exe, .msi, .bat, .lnk) con un clic, sobre Proton. Apagado mientras no se active.

  exe.py estado                  si está activo, qué falta y qué programas hay (JSON)
  exe.py activar | desactivar    asocia los .exe a esto, o devuelve la asociación que hubiera
  exe.py abrir <archivo>         lo que ejecuta el explorador: pregunta en el shell antes de abrir nada
  exe.py info <archivo>          nombre, editor, versión e icono del programa (JSON)
  exe.py ejecutar <archivo> [entorno]
  exe.py opcion <clave> <valor>  versión de Proton, GameMode, MangoHud, Gamescope… para todos los programas
  exe.py herramienta <ajustes|desinstalar|registro|cerrar>
  exe.py olvidar <id>            quita un programa del menú Inicio
  exe.py borrar-entorno          manda el «Windows» entero a la papelera

Todos comparten un entorno, como un PC con Windows: lo que instala uno lo ven los demás. «aparte» usa uno
propio para ese programa. Los programas corren con tu usuario y ven tus archivos: Proton no es un sandbox.
"""
import glob
import hashlib
import json
import mmap
import os
import re
import shutil
import struct
import subprocess
import sys
from pathlib import Path

CASA = Path.home()
DATOS = Path(os.environ.get("XDG_DATA_HOME") or CASA / ".local/share")
ESTADO = Path(os.environ.get("XDG_STATE_HOME") or CASA / ".local/state") / "caelestia"
CACHE = Path(os.environ.get("XDG_CACHE_HOME") or CASA / ".cache") / "caelestia/windows"
RAIZ = DATOS / "caelestia/windows"
APPS = DATOS / "applications"
MANEJA = "caelestia-windows.desktop"
TIPOS = ["application/vnd.microsoft.portable-executable", "application/x-msdownload", "application/x-ms-dos-executable",
         "application/x-dosexec", "application/x-msi", "application/x-ms-shortcut", "application/x-bat"]
PROTON = ["/usr/share/steam/compatibilitytools.d/proton-cachyos-slr", "/usr/share/steam/compatibilitytools.d/proton-cachyos",
          "/usr/share/steam/compatibilitytools.d/proton-ge-custom"]
YO = Path(__file__).resolve()


def gio():
    import warnings
    warnings.filterwarnings("ignore")  # avisos de que DesktopAppInfo se mudará a GioUnix
    from gi.repository import Gio
    return Gio


OPCIONES = {"proton": str, "gamemode": bool, "mangohud": bool, "gamescope": bool, "wayland": bool, "wined3d": bool}


def opciones():
    return lee(ESTADO / "windows.json").get("opciones", {})


def protones():
    """Los Proton instalados, por nombre. umu sabe bajar GE-Proton él solo."""
    out = []
    for d in sorted([*glob.glob("/usr/share/steam/compatibilitytools.d/*"), *glob.glob(f"{CASA}/.steam/root/compatibilitytools.d/*"),
                     *glob.glob(f"{DATOS}/Steam/steamapps/common/Proton*")]):
        if os.path.exists(f"{d}/proton"):
            v = (Path(d, "version").read_text().split() or [""])[-1] if Path(d, "version").exists() else ""
            out.append({"ruta": d, "nombre": os.path.basename(d), "version": v})
    return [*out, {"ruta": "GE-Proton", "nombre": "GE-Proton", "version": ""}]


def proton():
    elegido = opciones().get("proton", "")
    if elegido == "GE-Proton" or elegido and os.path.exists(f"{elegido}/proton"):
        return elegido
    return next((p for p in PROTON if os.path.exists(f"{p}/proton")), "")


def opcion(clave, valor):
    if clave not in OPCIONES or clave == "proton" and valor and valor not in [p["ruta"] for p in protones()]:
        sys.exit("opción no válida")
    guarda(opciones={**opciones(), clave: valor if OPCIONES[clave] is str else valor == "1"})
    return estado()


def entorno(nombre):
    return RAIZ / re.sub(r"[^\w.-]+", "-", nombre or "windows")[:60]


# ---- Lo que dice el propio archivo (formato PE)
class PE:
    def __init__(self, ruta):
        with open(ruta, "rb") as f:  # los instaladores grandes llevan los recursos al final
            self.d = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
        pe = struct.unpack_from("<I", self.d, 0x3C)[0]
        if self.d[pe:pe + 4] != b"PE\0\0":
            raise ValueError("no es un programa de Windows")
        n, tam = struct.unpack_from("<H", self.d, pe + 6)[0], struct.unpack_from("<H", self.d, pe + 20)[0]
        opt = pe + 24
        self.bits = 64 if struct.unpack_from("<H", self.d, opt)[0] == 0x20B else 32
        dirs = opt + (112 if self.bits == 64 else 96)
        self.consola = struct.unpack_from("<H", self.d, opt + 68)[0] == 3
        self.recursos = struct.unpack_from("<I", self.d, dirs + 16)[0]
        self.firmado = struct.unpack_from("<I", self.d, dirs + 36)[0] > 0
        self.secciones = [struct.unpack_from("<IIII", self.d, opt + tam + 40 * i + 8) for i in range(n)]

    def sitio(self, rva):
        for tam, va, crudo, donde in self.secciones:
            if va <= rva < va + max(tam, crudo):
                return donde + rva - va
        raise ValueError("fuera de rango")

    def hijos(self, dentro):
        base = self.sitio(self.recursos)
        a, b = struct.unpack_from("<HH", self.d, base + dentro + 12)
        return {k: v for k, v in (struct.unpack_from("<II", self.d, base + dentro + 16 + 8 * i) for i in range(min(a + b, 4096)))}

    def dato(self, v):  # baja por el primer idioma hasta los bytes
        while v & 0x80000000:
            v = next(iter(self.hijos(v & 0x7FFFFFFF).values()))
        rva, tam = struct.unpack_from("<II", self.d, self.sitio(self.recursos) + v)
        s = self.sitio(rva)
        return self.d[s:s + tam]

    def recurso(self, tipo):
        v = self.hijos(0).get(tipo) if self.recursos else None
        return self.hijos(v & 0x7FFFFFFF) if v else {}

    def textos(self):
        r = self.recurso(16)
        if not r:
            return {}
        t = self.dato(next(iter(r.values()))).decode("utf-16-le", "replace")
        out = {}
        for k in ("FileDescription", "ProductName", "CompanyName", "FileVersion"):
            i = t.find(k + "\0")
            if i >= 0:
                out[k] = t[i + len(k):].lstrip("\0").split("\0")[0].strip()
        return out

    def icono(self):
        grupos, iconos = self.recurso(14), self.recurso(3)
        if not grupos or not iconos:
            return b""
        g = self.dato(next(iter(grupos.values())))
        n = struct.unpack_from("<H", g, 4)[0]
        cab, cuerpo = struct.pack("<HHH", 0, 1, n), b""
        for i in range(n):
            e = g[6 + 14 * i:6 + 14 * i + 14]
            img = self.dato(iconos[struct.unpack_from("<H", e, 12)[0]])
            cab += e[:8] + struct.pack("<II", len(img), 6 + 16 * n + len(cuerpo))
            cuerpo += img
        return cab + cuerpo


def info(ruta):
    p = Path(ruta)
    r = {"archivo": str(p), "nombre": p.stem, "editor": "", "version": "", "icono": "", "bits": 0, "firmado": False, "tipo": p.suffix[1:].lower(),
         "size": p.stat().st_size, "internet": p.resolve().is_relative_to(CASA / "Downloads") or b"user.xdg.origin.url" in b"".join(map(os.fsencode, os.listxattr(p)))}
    if r["tipo"] in ("exe", "scr"):
        try:
            pe = PE(ruta)
            t = pe.textos()
            r.update(nombre=t.get("FileDescription") or t.get("ProductName") or p.stem, editor=t.get("CompanyName", ""),
                     version=t.get("FileVersion", ""), bits=pe.bits, firmado=pe.firmado, consola=pe.consola)
            ico = pe.icono()
            if ico:
                CACHE.mkdir(parents=True, exist_ok=True)
                f = CACHE / (hashlib.sha1(ico).hexdigest()[:16] + ".ico")
                if not f.exists():
                    f.write_bytes(ico)
                r["icono"] = str(f)
        except (ValueError, struct.error, KeyError, IndexError, StopIteration, RecursionError):
            r["roto"] = open(p, "rb").read(2) != b"MZ"
    return r


# ---- Accesos directos que crean los instaladores
def destino_lnk(f, base):
    d = f.read_bytes()
    if len(d) < 76 or d[:4] != b"\x4c\0\0\0":
        return None
    banderas, i = struct.unpack_from("<I", d, 20)[0], 76
    if banderas & 1:
        i += 2 + struct.unpack_from("<H", d, i)[0]
    if not banderas & 2:
        return None
    ini = i + struct.unpack_from("<I", d, i + 16)[0]
    ruta = d[ini:d.index(b"\0", ini)].decode("latin-1")
    m = re.fullmatch(r"([A-Za-z]):\\(.+\.exe)", ruta, re.I)
    if not m or m[1].lower() != "c":
        return None
    actual = base / "drive_c"
    for parte in m[2].split("\\"):  # Windows no distingue mayúsculas y Linux sí
        actual = next((x for x in actual.iterdir() if x.name.lower() == parte.lower()), None) if actual.is_dir() else None
        if actual is None:
            return None
    return actual


def anota_programas(base):
    """Un acceso en el menú Inicio por cada programa que se haya instalado en el entorno."""
    vistos = {}
    for patron in ("ProgramData/Microsoft/Windows/Start Menu", "users/*/AppData/Roaming/Microsoft/Windows/Start Menu", "users/*/Desktop", "users/Public/Desktop"):
        for f in glob.glob(f"{glob.escape(str(base))}/drive_c/{patron}/**/*.lnk", recursive=True):
            try:
                exe = destino_lnk(Path(f), base)
            except (OSError, ValueError, struct.error):
                continue
            if exe and not re.search(r"unins|desinstal", f"{exe.name} {Path(f).stem}", re.I):
                vistos.setdefault(exe, Path(f).stem)
    olvidados = lee(ESTADO / "windows.json").get("olvidados", [])
    nuevos = []
    for exe, nombre in vistos.items():
        clave = "caelestia-win-" + hashlib.sha1(str(exe).encode()).hexdigest()[:10]
        d = APPS / f"{clave}.desktop"
        if d.exists() or clave in olvidados:
            continue
        icono = info(exe)["icono"] or "application-x-executable"
        if icono.startswith("/"):  # la caché se puede vaciar y el menú Inicio se quedaría sin él
            fijo = DATOS / f"icons/{clave}.ico"
            fijo.parent.mkdir(parents=True, exist_ok=True)
            icono = str(shutil.copyfile(icono, fijo))
        APPS.mkdir(parents=True, exist_ok=True)
        limpio = re.sub(r"[\r\n]", " ", nombre)
        d.write_text(f"[Desktop Entry]\nType=Application\nName={limpio}\nIcon={icono}\nCategories=Wine;\nComment=Windows\n"
                     f'Exec={cita(YO)} ejecutar {cita(exe)} {cita(base.name)}\nX-Caelestia-Exe={exe}\nX-Caelestia-Entorno={base.name}\n')
        nuevos.append(limpio)
    return nuevos


def cita(x):  # reglas de Exec= en los .desktop
    return '"' + re.sub(r'(["`$\\])', r"\\\1", str(x)).replace("\\", "\\\\").replace("%", "%%") + '"'


def lee(f):
    try:
        return json.loads(Path(f).read_text())
    except (OSError, ValueError):
        return {}


def guarda(**kw):
    ESTADO.mkdir(parents=True, exist_ok=True)
    f = ESTADO / "windows.json"
    f.write_text(json.dumps({**lee(f), **kw}, ensure_ascii=False))


def programas():
    out = []
    for f in sorted(APPS.glob("caelestia-win-*.desktop")):
        c = dict(x.split("=", 1) for x in f.read_text().splitlines() if "=" in x)
        out.append({"id": f.stem, "nombre": c.get("Name", ""), "icono": c.get("Icon", ""), "exe": c.get("X-Caelestia-Exe", ""), "entorno": c.get("X-Caelestia-Entorno", ""),
                    "existe": os.path.exists(c.get("X-Caelestia-Exe", ""))})
    return out


def estado():
    d = gio().AppInfo.get_default_for_type(TIPOS[0], False)
    existe = RAIZ.is_dir()
    return {"activo": bool(d and d.get_id() == MANEJA), "motor": bool(shutil.which("umu-run")), "proton": os.path.basename(proton()),
            "opciones": opciones(), "usa": proton(), "protones": protones(), "hay": {x: bool(shutil.which(y)) for x, y in (("gamemode", "gamemoderun"), ("mangohud", "mangohud"), ("gamescope", "gamescope"))},
            "wine": subprocess.run(["wine", "--version"], capture_output=True, text=True).stdout.strip() if shutil.which("wine") else "",
            "otra": d.get_display_name() if d and d.get_id() != MANEJA else "", "runtime": (DATOS / "umu").is_dir(),
            "entornos": sorted(x.name for x in RAIZ.iterdir() if x.is_dir()) if existe else [],
            "ocupa": int(subprocess.run(["du", "-sb", str(RAIZ)], capture_output=True, text=True).stdout.split("\t")[0] or 0) if existe else 0,
            "programas": programas()}


def asociaciones(cambia):
    """Edita ~/.config/mimeapps.list: `cambia(leer, poner)` con cada tipo; poner(tipo, "") quita la entrada."""
    gio()
    from gi.repository import GLib
    f = Path(os.environ.get("XDG_CONFIG_HOME") or CASA / ".config") / "mimeapps.list"
    k = GLib.KeyFile()
    if f.exists():
        k.load_from_file(str(f), GLib.KeyFileFlags.KEEP_COMMENTS)
    grupo = "Default Applications"

    def leer(t):
        try:
            return k.get_string(grupo, t)
        except GLib.Error:
            return ""

    def poner(t, v):
        if v:
            k.set_string(grupo, t, v)
        elif leer(t):
            k.remove_key(grupo, t)

    cambia(leer, poner)
    f.parent.mkdir(parents=True, exist_ok=True)
    k.save_to_file(str(f))


def activar():
    antes = {}

    def cambia(leer, poner):
        for t in TIPOS:
            if leer(t) != MANEJA + ";" and leer(t) != MANEJA:
                antes[t] = leer(t)
            poner(t, MANEJA)
    APPS.mkdir(parents=True, exist_ok=True)
    (APPS / MANEJA).write_text(f"[Desktop Entry]\nType=Application\nName=Windows\nIcon=wine\nNoDisplay=true\nExec={cita(YO)} abrir %f\nMimeType={';'.join(TIPOS)};\n")
    subprocess.run(["update-desktop-database", str(APPS)], capture_output=True)
    asociaciones(cambia)
    if antes:
        guarda(antes=antes)


def desactivar():
    if not (APPS / MANEJA).exists():
        return
    antes = lee(ESTADO / "windows.json").get("antes", {})

    def cambia(leer, poner):
        for t in TIPOS:
            if leer(t).startswith(MANEJA):  # lo que hayas cambiado tú después se respeta
                poner(t, antes.get(t, ""))
    asociaciones(cambia)
    (APPS / MANEJA).unlink(missing_ok=True)
    subprocess.run(["update-desktop-database", str(APPS)], capture_output=True)


# ---- Abrir
def shell(*args):
    return subprocess.run(["qs", "-c", "caelestia", "ipc", "call", "win11", *args], capture_output=True, timeout=5).returncode == 0


def umu(base, *args, juego=False, **kw):
    base.mkdir(parents=True, exist_ok=True)
    env = {**os.environ, "WINEPREFIX": str(base), "GAMEID": "umu-default", "STORE": "none",
           "PROTON_VERB": "run",  # si no, el segundo programa espera a que se cierre el primero
           "WINEDEBUG": os.environ.get("WINEDEBUG", "-all")}
    if proton():
        env["PROTONPATH"] = proton()
    o = opciones() if juego else {}
    env.update({k: "1" for k, x in (("MANGOHUD", "mangohud"), ("PROTON_ENABLE_WAYLAND", "wayland"), ("PROTON_USE_WINED3D", "wined3d")) if o.get(x)})
    antes = ["gamemoderun"] if o.get("gamemode") and shutil.which("gamemoderun") else []
    if o.get("gamescope") and shutil.which("gamescope"):
        antes = ["gamescope", "-f", "-F", "fsr", "--", *antes]
    return subprocess.run([*antes, "umu-run", *args], env=env, **kw)


def ejecutar(ruta, nombre=""):
    p, base = Path(ruta).resolve(), entorno(nombre)
    if not shutil.which("umu-run"):
        shell("exeFallo", p.stem, "motor")
        sys.exit(1)
    args = {".msi": ["msiexec", "/i", str(p)], ".bat": ["cmd", "/c", str(p)], ".cmd": ["cmd", "/c", str(p)], ".lnk": ["start", "/unix", str(p)]}.get(p.suffix.lower(), [str(p)])
    ESTADO.mkdir(parents=True, exist_ok=True)
    registro = ESTADO / "windows.log"
    shell("exeEspera", p.stem)
    with registro.open("w") as log:
        r = umu(base, *args, juego=True, cwd=p.parent, stdin=subprocess.DEVNULL, stdout=log, stderr=subprocess.STDOUT)
    nuevos = anota_programas(base)
    shell("exeFin", p.stem, "" if r.returncode == 0 else str(r.returncode), ", ".join(nuevos[:4]))
    return r.returncode


def main(a):
    que, resto = (a or [""])[0], a[1:]
    if que == "estado":
        return estado()
    if que in ("activar", "desactivar"):
        (activar if que == "activar" else desactivar)()
        return estado()
    if que == "opcion" and len(resto) == 2:
        return opcion(*resto)
    if que == "info" and resto:
        return info(resto[0])
    if que == "abrir" and resto:
        f = os.path.abspath(resto[0])
        if not shell("exe", f):  # sin shell no hay a quién preguntar, y no se abre a ciegas
            subprocess.run(["notify-send", "-i", "wine", Path(f).name, "El shell no responde; no se abrió el programa."])
        return None
    if que == "ejecutar" and resto:
        sys.exit(ejecutar(*resto[:2]))
    if que == "herramienta" and resto:
        orden = {"ajustes": ["winecfg"], "desinstalar": ["uninstaller"], "registro": ["regedit"], "cerrar": ["wineboot", "-k"]}[resto[0]]
        base = entorno(resto[1] if len(resto) > 1 else "")
        umu(base, *orden, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return None
    if que == "olvidar" and resto and re.fullmatch(r"caelestia-win-[0-9a-f]{10}", resto[0]):
        guarda(olvidados=[*lee(ESTADO / "windows.json").get("olvidados", []), resto[0]])
        (APPS / f"{resto[0]}.desktop").unlink(missing_ok=True)
        return estado()
    if que == "borrar-entorno":
        for f in APPS.glob("caelestia-win-*.desktop"):
            f.unlink()
        if RAIZ.is_dir():
            subprocess.run(["gio", "trash", str(RAIZ)], check=True)
        return estado()
    sys.exit(__doc__)


r = main(sys.argv[1:])
if r is not None:
    json.dump(r, sys.stdout, ensure_ascii=False)
