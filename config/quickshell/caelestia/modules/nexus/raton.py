#!/usr/bin/env python3
"""DPI y hercios que el mouse guarda en su memoria: Redragon y otros con chip Holtek (04d9:fcXX).

Corre como root (pkexec) mientras la página está abierta y lee órdenes en JSON, una por línea:
  {"que":"leer"}
  {"que":"poner","perfil":0,"activa":1,"etapas":[[1,11],[1,23],…],"hz":1000}

Con `raton.py lista`, sin permisos, dice qué ratones hay y cuáles guardan sus DPI así.

El protocolo no lo publica el fabricante; es el que descifraron mouse_m908 (GPL-3) y redragon-mouse-linux (MIT).
Por eso no se escribe nada que no se haya leído antes igual dos veces y con sentido, se vuelve a leer después y,
si no quedó como debía, se devuelve lo que había. Cada lectura guarda una copia.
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
        if r[2] != dir & 255 or r[3] != dir >> 8:
            raise Fallo("incompatible")
        return r[8:8 + n]

    def pon(self, dir, datos):
        self.manda([2, 0xF3, dir & 255, dir >> 8, len(datos), 0, 0, 0, *datos], 16)


def foto(r):
    return [r.lee(ACTIVO, 2), *(r.lee(d, 32) for d in PERFILES), *(r.lee(d, 1) for d in HERCIOS)]


def entiende(f):
    """De bytes a ajustes. Falla con cualquier valor que no tenga sentido: sería otro protocolo."""
    perfiles = []
    for pag, hz in zip(f[1:6], f[6:11]):
        etapas = [list(pag[2 + 6 * i:7 + 6 * i]) for i in range(5)]
        if pag[0] > 4 or hz[0] not in HZ or any(e[0] > 1 or e[2] > 1 or e[1] == 0 and e[0] for e in etapas) or not any(e[0] for e in etapas):
            raise Fallo("incompatible")
        perfiles.append({"activa": pag[0], "hz": HZ[hz[0]], "etapas": [[e[0], e[1] | e[2] << 8] for e in etapas]})
    if f[0][0] > 4:
        raise Fallo("incompatible")
    return {"perfil": f[0][0], "perfiles": perfiles}


def leer(r):
    a, b = foto(r), foto(r)
    if a != b:
        raise Fallo("incompatible")
    return a


def cambios(p):
    """Lo que hay que escribir, comprobado entero antes de mandar el primer byte."""
    n, activa, etapas, hz = p["perfil"], p["activa"], p["etapas"], p["hz"]
    if n not in range(5) or activa not in range(5) or len(etapas) != 5 or hz not in HZ.values() or not etapas[activa][0]:
        raise Fallo("no-valido")
    out = [(PERFILES[n], [activa]), (HERCIOS[n], [next(k for k, v in HZ.items() if v == hz)])]
    for i, (usa, cod) in enumerate(etapas):
        if usa not in (0, 1) or not 1 <= cod <= 0x1FF:
            raise Fallo("no-valido")
        out.append((PERFILES[n] + 2 + 6 * i, [usa, cod & 255, cod >> 8]))
    return out


def poner(r, p):
    lista = cambios(p)
    entiende(leer(r))
    antes = [(d, list(r.lee(d, len(v)))) for d, v in lista]

    def escribe(xs):
        for d, v in xs:
            r.pon(d, v)
        for b in APLICA:
            r.manda([2, 0xF1, 2, b], 16)
        return all(list(r.lee(d, len(v))) == v for d, v in xs)

    if not escribe(lista):
        escribe(antes)
        raise Fallo("no-confirmado")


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
                if p["que"] == "poner":
                    poner(m, p)
                f = leer(m)
            r["datos"] = {"id": f"04d9:{pid:04x}", **entiende(f), "crudo": [x.hex() for x in f]}
        except Fallo as e:
            r.update(ok=False, error=str(e))
        except Exception as e:  # un fallo no cierra la sesión: se cuenta y se sigue
            r.update(ok=False, error=f"{type(e).__name__}: {e}")
        print(json.dumps(r), flush=True)


if __name__ == "__main__":
    main()
