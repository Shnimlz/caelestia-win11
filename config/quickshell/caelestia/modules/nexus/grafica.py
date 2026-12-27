#!/usr/bin/env python3
"""Qué da de sí la tarjeta gráfica y qué se puede ajustar de verdad en ella (AMD por sysfs, NVIDIA por nvidia-smi).

  grafica.py lista     lo que hay (JSON), sin permisos
  grafica.py           como root (pkexec): órdenes en JSON por la entrada
       {"que":"poner","id":"card1","nivel":"auto|high","vatios":120}   se mantiene al reiniciar en AMD
       {"que":"juegos","id":"card1"}    que GameMode la suba al máximo solo mientras juegas
"""
import configparser
import glob
import json
import os
import re
import subprocess
import sys

TMPFILES = "/etc/tmpfiles.d/caelestia-grafica.conf"
GAMEMODE = "/etc/gamemode.ini"


def lee(f, si_no=""):
    try:
        with open(f) as x:
            return x.read().strip()
    except OSError:
        return si_no


def orden(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=15)
    except (OSError, subprocess.TimeoutExpired):
        return subprocess.CompletedProcess(a, 127, "", "")


def nombre(pci):
    r = orden("lspci", "-s", pci).stdout
    m = re.findall(r"\[([^\]]+)\]", r)
    return re.sub(r"^.*?: ", "", r).strip() if not m else m[-1]


def gamemode():
    c = configparser.ConfigParser(comment_prefixes=(";", "#"), strict=False)
    try:
        c.read(GAMEMODE)
    except configparser.Error:
        pass
    return c["gpu"] if c.has_section("gpu") else {}


def lista():
    out, gm = [], gamemode()
    for c in sorted(glob.glob("/sys/class/drm/card[0-9]*")):
        d, id = f"{c}/device", os.path.basename(c)
        marca = {"0x1002": "amd", "0x10de": "nvidia", "0x8086": "intel"}.get(lee(f"{d}/vendor"))
        if "-" in id or not marca:
            continue
        pci = os.path.basename(os.path.realpath(d))
        g = {"id": id, "marca": marca, "nombre": nombre(pci), "nivel": "", "vatios": 0, "min": 0, "max": 0, "defecto": 0, "vram": 0, "rebar": None,
             "juegos": gm.get("apply_gpu_optimisations") == "accept-responsibility" and gm.get("gpu_device") == id[4:]
             and (gm.get("amd_performance_level") == "high" or gm.get("nv_powermizer_mode") == "1")}
        if marca == "amd":
            hw = next(iter(glob.glob(f"{d}/hwmon/hwmon*")), "")
            w = {k: int(lee(f"{hw}/power1_cap{s}", "0") or 0) // 1000000 for k, s in (("vatios", ""), ("min", "_min"), ("max", "_max"), ("defecto", "_default"))}
            total, visible = int(lee(f"{d}/mem_info_vram_total", "0")), int(lee(f"{d}/mem_info_vis_vram_total", "0"))
            g.update(w, nivel=lee(f"{d}/power_dpm_force_performance_level"), vram=total, rebar=visible >= total if total else None)
        elif marca == "nvidia":
            q = orden("nvidia-smi", "-i", pci, "--query-gpu=name,memory.total,power.limit,power.min_limit,power.max_limit,power.default_limit", "--format=csv,noheader,nounits").stdout.strip().split(", ")
            if len(q) == 6:
                n = [int(float(x)) if re.fullmatch(r"[\d.]+", x) else 0 for x in q[1:]]
                g.update(nombre=q[0], vram=n[0] << 20, vatios=n[1], min=n[2], max=n[3], defecto=n[4])
            b = re.search(r"BAR1 Memory Usage\s+Total\s+: (\d+) MiB", orden("nvidia-smi", "-i", pci, "-q", "-d", "MEMORY").stdout)
            g["rebar"] = int(b[1]) << 20 >= g["vram"] * 0.9 if b and g["vram"] else None
        out.append(g)
    return out


class Fallo(Exception):
    pass


def tarjeta(p):
    g = next((x for x in lista() if x["id"] == p["id"]), None)
    if not g:
        raise Fallo("no-hay")
    return g


def poner(p):
    g = tarjeta(p)
    nivel, w = p["nivel"], int(p["vatios"])
    if nivel not in ("auto", "high") or g["max"] and not g["min"] <= w <= g["max"]:
        raise Fallo("no-valido")
    if g["marca"] == "nvidia":
        # shortcut: el límite de NVIDIA dura hasta reiniciar; si alguien lo pide fijo, hará falta un servicio
        if orden("nvidia-smi", "-i", os.path.basename(os.path.realpath(f"/sys/class/drm/{g['id']}/device")), "-pl", str(w)).returncode:
            raise Fallo("no-aceptado")
        return
    d = os.path.realpath(f"/sys/class/drm/{g['id']}/device")
    hw = next(iter(glob.glob(f"{d}/hwmon/hwmon*")), "")
    pares = [(f"{d}/power_dpm_force_performance_level", nivel)] + ([(f"{hw}/power1_cap", str(w * 1000000))] if g["max"] else [])
    for f, v in pares:
        with open(f, "w") as x:
            x.write(v)
    # systemd lo repite en cada arranque; hwmon cambia de número, de ahí el asterisco
    with open(TMPFILES, "w") as x:
        x.write("# Lo escribe Configuración (Juegos > Tarjeta gráfica). Bórralo para volver a lo normal.\n"
                + "".join(f"w {re.sub(r'hwmon[0-9]+/', 'hwmon*/', f)} - - - - {v}\n" for f, v in pares))


def juegos(p):
    g = tarjeta(p)
    texto = lee(GAMEMODE) + "\n"
    if texto.strip():
        with open(GAMEMODE + ".anterior", "w") as x:
            x.write(texto)
    texto = re.sub(r"(?ms)^\[gpu\].*?(?=^\[|\Z)", "", texto)
    ajuste = "nv_powermizer_mode=1" if g["marca"] == "nvidia" else "amd_performance_level=high"
    with open(GAMEMODE, "w") as x:
        x.write(f"{texto.rstrip()}\n\n[gpu]\napply_gpu_optimisations=accept-responsibility\ngpu_device={g['id'][4:]}\n{ajuste}\n".lstrip())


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
            {"lista": lambda _: None, "poner": poner, "juegos": juegos}[p["que"]](p)
        except Fallo as e:
            r.update(ok=False, error=str(e))
        except Exception as e:
            r.update(ok=False, error=f"{type(e).__name__}: {e}")
        r["datos"] = lista()
        print(json.dumps(r), flush=True)


if __name__ == "__main__":
    main()
