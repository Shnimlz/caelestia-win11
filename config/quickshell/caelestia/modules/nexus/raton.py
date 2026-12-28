#!/usr/bin/env python3
"""DPI, hercios y botones que el mouse guarda en su memoria: Redragon y otros con chip Holtek (04d9:fcXX).

Corre como root (pkexec) mientras la página está abierta y lee órdenes en JSON, una por línea:
  {"que":"leer"}
  {"que":"poner","perfil":0,"activa":1,"etapas":[[1,11],[1,23],…],"hz":1000}
  {"que":"boton","perfil":0,"boton":3,"equipo":true}   que mande una tecla al equipo, o lo que hacía de fábrica
  {"que":"restaurar"}                                  todo como estaba antes de tocarlo la primera vez

Con `raton.py lista`, sin permisos, dice qué ratones hay y cuáles guardan sus DPI así.

El protocolo no lo publica el fabricante; es el que descifraron mouse_m908 (GPL-3) y redragon-mouse-linux (MIT).
Por eso no se escribe nada que no se haya leído antes igual dos veces y con sentido; después se lee la memoria
entera y, si cambió algo que no tocaba, se devuelve lo que había. La primera copia queda en /var/lib/caelestia-win11.
"""
import fcntl
import glob
import json
import os
import sys
import time

PERFILES = [0x42, 0x102, 0x1B2, 0x262, 0x312]
HERCIOS = [0x32, 0x34, 0x36, 0x38, 0x3A]
HZ = {1: 1000, 2: 500, 4: 250, 8: 125}
ACTIVO = 0x2C
FIN = 0x4A0
COPIAS = "/var/lib/caelestia-win11"
# Botones que resuelve el propio mouse, así que el equipo no se entera: número → lo que hacen de fábrica. Comprobado
# en el M612. Cedidos al equipo mandan F13, F14…, que ningún teclado normal tiene
INTERNOS = {3: [0x99, 0x81, 3, 0], 6: [0x8A, 0, 0, 0], 7: [0x89, 0, 0, 0], 8: [0x9B, 8, 0, 0], 9: [0x8D, 0, 0, 0]}
TECLAS = {b: [0x90, 0, 0x68 + i, 0] for i, b in enumerate(INTERNOS)}
APLICA = (0x04, 0x01, 0x02, 0x08, 0x10)


NOMBRES = {0xFC61: "Redragon M612-RGB Predator", 0xFC5C: "Redragon M721-Pro Lonewolf2", 0xFC4D: "Redragon M908 Impact", 0xFC4F: "Redragon M719 Invader",
           0xFC38: "Redragon M607 Griffin", 0xFC30: "Redragon M711 Cobra", 0xFC39: "Redragon M715 Dagger", 0xFC2A: "Redragon M709 Tiger",
           0xFC5F: "Redragon M808-RGB", 0xFC56: "Redragon M801 Mammoth", 0xFC49: "Redragon M910 Ranger", 0xFC42: "Redragon M909 Emperor"}


class Fallo(Exception):
    pass


def busca():
    """El hidraw de la interfaz del fabricante (página 0xFFA0 con los informes 2 y 3)."""
    for d in sorted(glob.glob("/sys/class/hidraw/hidraw*")):
        with open(f"{d}/device/uevent") as f:
            u = dict(x.split("=", 1) for x in f.read().splitlines() if "=" in x)
        _, v, p = u.get("HID_ID", "0:0:0").split(":")
        with open(f"{d}/device/report_descriptor", "rb") as f:
            r = f.read()
        if int(v, 16) == 0x04D9 and int(p, 16) >> 8 == 0xFC and b"\x06\xa0\xff" in r and b"\x85\x02" in r and b"\x85\x03" in r:
            return f"/dev/{os.path.basename(d)}", int(p, 16)
    raise Fallo("no-hay")


class Raton:
    def __init__(self, ruta):
        self.f = os.open(ruta, os.O_RDWR)

    def manda(self, datos, largo):
        b = bytearray(datos).ljust(largo, b"\0")
        fcntl.ioctl(self.f, 0xC0004806 | largo << 16, b)
        time.sleep(0.01)

    def recibe(self, informe, largo):
        b = bytearray([informe]).ljust(largo, b"\0")
        fcntl.ioctl(self.f, 0xC0004807 | largo << 16, b, True)
        return bytes(b)

    def __enter__(self):
        self.manda([2, 0xF5, 0], 16)
        return self

    def __exit__(self, *_):  # sin este cierre el mouse deja de mover el puntero
        self.manda([2, 0xF5, 1], 16)

    def lee(self, dir, n):
        informe, largo = (2, 16) if n <= 8 else (3, 64)
        self.manda([informe, 0xF2, dir & 255, dir >> 8, n, 0, 0, 0], largo)
        r = self.recibe(informe, largo)
        if r[2] != dir & 255 or r[4] != n: # r[3] no es la dirección en todos: el M612 contesta siempre 0x32
            raise Fallo("incompatible")
        return r[8:8 + n]

    def pon(self, dir, datos):
        self.manda([2, 0xF3, dir & 255, dir >> 8, len(datos), 0, 0, 0, *datos], 16)


def foto(r):
    return [r.lee(ACTIVO, 2), *(r.lee(d, 32) for d in PERFILES), *(r.lee(d, 1) for d in HERCIOS),
            *(r.lee(d + 0x40, 32) + r.lee(d + 0x60, 8) for d in PERFILES)]


def volcado(r):
    """La memoria de ajustes entera: es la copia que permite volver atrás pase lo que pase."""
    return b"".join(r.lee(d, 32) for d in range(0, FIN, 32))


def entiende(f):
    """De bytes a ajustes. Falla con cualquier valor que no tenga sentido: sería otro protocolo."""
    perfiles = []
    for pag, hz, bot in zip(f[1:6], f[6:11], f[11:16]):
        # Cada nivel: si se usa, DPI en horizontal y, en algunos modelos, también en vertical
        etapas = [list(pag[2 + 6 * i:7 + 6 * i]) for i in range(5)]
        if pag[0] > 4 or hz[0] not in HZ or any(e[0] > 1 or e[2] > 1 or e[1] == 0 and e[0] for e in etapas) or not any(e[0] for e in etapas):
            raise Fallo("incompatible")
        botones = {b: list(bot[4 * b:4 * b + 4]) for b in INTERNOS}
        # Solo se ofrecen si los tres primeros son izquierdo, derecho y central, y se reconoce lo que hacen
        normal = bot[0] == 0x81 and bot[4] == 0x82 and bot[8] == 0x83
        perfiles.append({"activa": pag[0], "hz": HZ[hz[0]], "etapas": [[e[0], e[1] | e[2] << 8] for e in etapas],
                         "botones": {b: v == TECLAS[b] for b, v in botones.items() if normal and v[0]}})
    if f[0][0] > 4:
        raise Fallo("incompatible")
    return {"perfil": f[0][0], "perfiles": perfiles}


def leer(r):
    a, b = foto(r), foto(r)
    if a != b:
        raise Fallo("incompatible")
    return a


def cambios(p, pag):
    """Lo que hay que escribir, comprobado entero antes de mandar el primer byte."""
    n, activa, etapas, hz = p["perfil"], p["activa"], p["etapas"], p["hz"]
    if n not in range(5) or activa not in range(5) or len(etapas) != 5 or hz not in HZ.values() or not etapas[activa][0]:
        raise Fallo("no-valido")
    out = [(PERFILES[n], [activa]), (HERCIOS[n], [next(k for k, v in HZ.items() if v == hz)])]
    # Con DPI vertical propio hay que escribir los dos: con uno a cero, el puntero solo se mueve en un eje
    ejes = 2 if any(pag[5 + 6 * i] or pag[6 + 6 * i] for i in range(5)) else 1
    for i, (usa, cod) in enumerate(etapas):
        if usa not in (0, 1) or not 1 <= cod <= 0x1FF:
            raise Fallo("no-valido")
        out.append((PERFILES[n] + 2 + 6 * i, [usa, *[cod & 255, cod >> 8] * ejes]))
    return out


def escribe(r, lista):
    for d, v in lista:
        r.pon(d, v)
    for b in APLICA:
        r.manda([2, 0xF1, 2, b], 16)


def diferencias(de, a):
    return [(d, list(a[d:d + 8])) for d in range(0, FIN, 8) if de[d:d + 8] != a[d:d + 8]]


def respaldo():
    return f"{COPIAS}/mouse-04d9-{busca()[1]:04x}.bin"


def guarda(r, lista, primera=True):
    """Escribe solo lo que cambia y comprueba la memoria entera; si algo no cuadra, la deja como estaba."""
    entiende(leer(r))
    antes = volcado(r)
    if primera and not os.path.exists(respaldo()):
        os.makedirs(COPIAS, exist_ok=True)
        with open(respaldo(), "wb") as f:
            f.write(antes)
    quiere = bytearray(antes)
    for d, v in lista:
        quiere[d:d + len(v)] = bytes(v)
    escribe(r, [(d, v) for d, v in lista if list(antes[d:d + len(v)]) != v])
    if (hay := volcado(r)) != quiere:
        escribe(r, diferencias(hay, antes))
        raise Fallo("no-confirmado")


def poner(r, p):
    if p.get("perfil") not in range(5):
        raise Fallo("no-valido")
    guarda(r, cambios(p, r.lee(PERFILES[p["perfil"]], 32)))


def boton(r, p):
    n, b = p["perfil"], p["boton"]
    if n not in range(5) or b not in entiende(leer(r))["perfiles"][n]["botones"]:
        raise Fallo("no-valido")
    guarda(r, [(PERFILES[n] + 0x40 + 4 * b, (TECLAS if p["equipo"] else INTERNOS)[b])])


def restaurar(r):
    with open(respaldo(), "rb") as f:
        copia = f.read()
    if len(copia) != FIN:
        raise Fallo("no-valido")
    guarda(r, diferencias(volcado(r), copia), False)


def lista():
    """Los ratones conectados. Un teclado con funciones de ratón tiene botones, pero también letras."""
    out = {}
    for d in glob.glob("/sys/class/input/input*"):
        lee = lambda x: open(f"{d}/{x}").read().strip()
        teclas = [int(x, 16) for x in lee("capabilities/key").split()]
        if len(teclas) < 5 or not teclas[-5] & 0x10000 or not int(lee("capabilities/rel").split()[-1], 16) & 3 or "keyboard" in lee("name").lower():
            continue
        v, p = int(lee("id/vendor"), 16), int(lee("id/product"), 16)
        if v or p:
            out[v, p] = {"id": f"{v:04x}:{p:04x}", "nombre": NOMBRES.get(p, lee("name")) if v == 0x04D9 else lee("name"), "memoria": False}
    try:
        p = busca()[1]
        if (0x04D9, p) in out:
            out[0x04D9, p]["memoria"] = True
    except (Fallo, OSError):
        pass
    return list(out.values())


def main():
    if sys.argv[1:] == ["lista"]:
        return print(json.dumps(lista()))
    if os.geteuid():
        sys.exit("hace falta ser root")
    for linea in sys.stdin:
        r = {"ok": True}
        try:
            p = json.loads(linea)
            r["que"] = p["que"]
            ruta, pid = busca()
            with Raton(ruta) as m:
                if p["que"] in ("poner", "boton"):
                    {"poner": poner, "boton": boton}[p["que"]](m, p)
                elif p["que"] == "restaurar":
                    restaurar(m)
                f = leer(m)
            r["datos"] = {"id": f"04d9:{pid:04x}", **entiende(f), "copia": os.path.exists(respaldo())}
        except Fallo as e:
            r.update(ok=False, error=str(e))
        except Exception as e:  # un fallo no cierra la sesión: se cuenta y se sigue
            r.update(ok=False, error=f"{type(e).__name__}: {e}")
        print(json.dumps(r), flush=True)


if __name__ == "__main__":
    main()
