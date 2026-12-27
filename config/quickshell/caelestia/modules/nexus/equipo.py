#!/usr/bin/env python3
"""Más datos del equipo para Configuración, en JSON. Solo lee y no necesita permisos.

Uso: equipo.py dispositivos | eventos [prioridad] | impresoras | cerca | fuentes
"""
import glob
import json
import os
import re
import subprocess
import sys

CASA = os.path.expanduser("~")


def lee(ruta):
    try:
        with open(ruta, errors="replace") as f:
            return f.read().strip()
    except OSError:
        return ""


def orden(*args, t=10):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=t, errors="replace", env={**os.environ, "LC_ALL": "C"}).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


# ---- Administrador de dispositivos --------------------------------------------------------------------------
# Clase PCI → categoría de Windows
PCI = {"03": "pantalla", "02": "red", "0403": "sonido", "0401": "sonido", "0402": "sonido", "01": "almacenamiento", "0c03": "usb", "0480": "multimedia", "0400": "multimedia",
       "0c05": "sistema", "05": "sistema", "06": "sistema", "08": "sistema", "10": "seguridad", "11": "sistema", "12": "sistema", "13": "sistema"}


def limpia(s):
    s = re.sub(r"\s*\[[0-9a-f]{4}\]$", "", s)
    return re.sub(r"Advanced Micro Devices, Inc\.( \[AMD(/ATI)?\])?", "AMD", s).replace(" Corporation", "").replace(" Co., Ltd.", "").replace(" Semiconductor", "")


def dispositivos():
    g = {}

    def mete(cat, nombre, **k):
        if nombre and not any(d["n"] == nombre and d.get("id") == k.get("id") for d in g.setdefault(cat, [])):
            g[cat].append({"n": nombre, **k})

    for bloque in orden("lspci", "-Dvmmnnk").split("\n\n"):
        d = dict(l.split(":\t", 1) for l in bloque.splitlines() if ":\t" in l)
        if "Class" not in d:
            continue
        cod = re.search(r"\[([0-9a-f]{4})\]$", d["Class"])[1]
        cat = PCI.get(cod) or PCI.get(cod[:2]) or "sistema"
        nombre = f'{limpia(d.get("Vendor", ""))} {limpia(d.get("Device", ""))}'
        if cat == "pantalla" and (m := re.search(r"\[([^\]]+)\]", limpia(d["Device"]))):
            nombre = f'{limpia(d["Vendor"])} {m[1]}'
        # Sin controlador solo es un problema en lo que debería tenerlo
        falla = not d.get("Driver") and cat in ("pantalla", "red", "sonido", "almacenamiento", "usb")
        mete(cat, nombre, id=d["Slot"], tipo=re.sub(r" \[.*", "", d["Class"]), driver=d.get("Driver", ""), falla=falla)

    for l in orden("lsusb").splitlines():
        m = re.match(r"Bus (\d+) Device (\d+): ID (\S+) ?(.*)", l)
        if m and "root hub" not in m[4] and m[4].strip():
            mete("usbd", limpia(m[4].strip()), id=f"{m[3]}", tipo=f"USB {int(m[1])}-{int(m[2])}", driver="")

    for bloque in lee("/proc/bus/input/devices").split("\n\n"):
        n = re.search(r'N: Name="(.*)"', bloque)
        h = re.search(r"H: Handlers=(.*)", bloque)
        if not n or not h or "PC Speaker" in n[1]:
            continue
        s = re.search(r"S: Sysfs=(.*)", bloque)
        teclas = re.search(r"B: KEY=(.*)", bloque)
        cat = "mouse" if "mouse" in h[1] else "teclado" if "kbd" in h[1] and teclas and len(teclas[1].split()) > 3 and "leds" in h[1] else "mandos" if "js" in h[1] else "hid"
        mete(cat, n[1], id=s[1] if s else "", tipo="", driver="")

    cpu = re.search(r"model name\s*: (.*)", lee("/proc/cpuinfo"))
    for i in range(os.cpu_count() or 1):
        mete("procesador", cpu[1] if cpu else os.uname().machine, id=f"cpu{i}", tipo=f"CPU {i}", driver=lee("/sys/devices/system/cpu/cpu0/cpufreq/scaling_driver"))
    for d in json.loads(orden("lsblk", "-J", "-d", "-o", "NAME,MODEL,TYPE,TRAN") or '{"blockdevices":[]}')["blockdevices"]:
        if d["type"] in ("disk", "rom") and not re.match(r"(loop|zram|ram)", d["name"]):
            mete("disco" if d["type"] == "disk" else "optico", (d.get("model") or d["name"]).strip(), id=f'/dev/{d["name"]}', tipo=(d.get("tran") or "").upper(), driver="")
    for a in sorted(glob.glob("/sys/class/drm/card*-*/status")):
        if lee(a) == "connected":
            edid = b""
            try:
                with open(os.path.dirname(a) + "/edid", "rb") as f:
                    edid = f.read()
            except OSError:
                pass
            nombre = next((edid[i + 5:i + 18].split(b"\n")[0].decode("latin-1").strip() for i in (54, 72, 90, 108) if edid[i:i + 5] == b"\0\0\0\xfc\0"), "Monitor")
            mete("monitor", nombre, id=re.sub(r"card\d+-", "", a.split("/")[-2]), tipo="", driver="")
    for v in sorted(glob.glob("/sys/class/video4linux/video*/name")):
        mete("camara", lee(v), id="", tipo="", driver="uvcvideo")
    for b in glob.glob("/sys/class/power_supply/*"):
        if lee(f"{b}/type") == "Battery" and lee(f"{b}/scope") != "Device":
            mete("bateria", f'{lee(f"{b}/manufacturer")} {lee(f"{b}/model_name")}'.strip() or os.path.basename(b), id=os.path.basename(b), tipo="", driver="")
    if os.path.exists("/sys/class/bluetooth/hci0"):
        drv = os.path.basename(os.path.realpath("/sys/class/bluetooth/hci0/device/driver"))
        mete("bluetooth", "Bluetooth", id="hci0", tipo="", driver=drv)
    for t in glob.glob("/dev/tpmrm*"):
        mete("seguridad", f'TPM {lee("/sys/class/tpm/tpm0/tpm_version_major") or ""}.0'.strip(), id=t, tipo="", driver="")
    placa = f'{lee("/sys/class/dmi/id/board_vendor")} {lee("/sys/class/dmi/id/board_name")}'.strip()
    mete("equipo", placa, id=lee("/sys/class/dmi/id/bios_version"), tipo="BIOS " + lee("/sys/class/dmi/id/bios_date"), driver="")
    return g


# ---- Visor de eventos ---------------------------------------------------------------------------------------
def eventos(prioridad="4", unidad=""):
    if not re.fullmatch(r"[0-7]", prioridad):
        prioridad = "4"
    filas, ultimo = [], None
    solo = [f"--unit={unidad}", f"--user-unit={unidad}"] if re.fullmatch(r"[\w@:.\\-]{1,200}", unidad) else []
    for l in orden("journalctl", "-b", "-q", "-r", "-n", "1500", *solo, "-p", prioridad, "-o", "json", "--output-fields=PRIORITY,SYSLOG_IDENTIFIER,_COMM,_SYSTEMD_UNIT,_SYSTEMD_USER_UNIT,_PID,MESSAGE", t=20).splitlines():
        try:
            e = json.loads(l)
        except ValueError:
            continue
        m = e.get("MESSAGE") or ""
        if isinstance(m, list):
            m = bytes(m).decode("utf-8", "replace")
        origen = e.get("SYSLOG_IDENTIFIER") or e.get("_COMM") or "?"
        clave = (origen, re.sub(r"\d+", "#", str(m))[:160])
        if clave == ultimo: # el mismo aviso, seguido: se cuenta en vez de repetirse
            filas[-1]["v"] += 1
            continue
        ultimo = clave
        filas.append({"k": e.get("__CURSOR", "")[-24:] + str(len(filas)), "p": int(e.get("PRIORITY", 6)), "o": origen, "u": e.get("_SYSTEMD_USER_UNIT") or e.get("_SYSTEMD_UNIT") or "",
                      "pid": e.get("_PID", ""), "t": int(e["__REALTIME_TIMESTAMP"]) // 1000, "m": str(m)[:1500], "v": 1})
    return filas[:400]


# ---- Impresoras ---------------------------------------------------------------------------------------------
def impresoras():
    cups = subprocess.run(["systemctl", "is-active", "--quiet", "cups.socket"]).returncode == 0 or subprocess.run(["systemctl", "is-active", "--quiet", "cups"]).returncode == 0
    hay = bool(orden("which", "lpstat"))
    if not hay or not cups:
        return {"cups": cups, "instalado": hay, "lista": []}
    por_defecto = re.search(r"destination: (\S+)", orden("lpstat", "-d"))
    lista = {}
    for l in orden("lpstat", "-v").splitlines():
        m = re.match(r"device for ([^:]+): (.*)", l)
        if m:
            lista[m[1]] = {"id": m[1], "uri": m[2], "nombre": m[1].replace("_", " "), "estado": "idle", "lugar": "", "motivo": "", "cola": []}
    actual = None
    for l in orden("lpstat", "-l", "-p").splitlines():
        m = re.match(r"printer (\S+) (?:is )?(idle|disabled|now printing)", l)
        if m and m[1] in lista:
            actual = lista[m[1]]
            actual["estado"] = "printing" if "printing" in m[2] else m[2]
        elif actual and (m := re.match(r"\s+(Description|Location|Alerts): (.*)", l)):
            if m[2]:
                actual[{"Description": "nombre", "Location": "lugar", "Alerts": "motivo"}[m[1]]] = m[2]
    for l in orden("lpstat", "-o").splitlines():
        m = re.match(r"(\S+)-(\d+)\s+(\S+)\s+(\d+)", l)
        if m and m[1] in lista:
            lista[m[1]]["cola"].append({"id": f"{m[1]}-{m[2]}", "de": m[3], "bytes": int(m[4])})
    return {"cups": True, "instalado": True, "defecto": por_defecto[1] if por_defecto else "", "lista": list(lista.values())}


def cerca():
    """Impresoras de la red que se anuncian solas (AirPrint, IPP Everywhere). Tarda lo que dure la búsqueda."""
    usadas = {re.sub(r"^\w+://|/.*$", "", l.split(": ", 1)[-1]) for l in orden("lpstat", "-v").splitlines()}
    salida = []
    for l in orden("ippfind", "-T", "4", "--exec", "echo", "{service_name}\t{service_uri}\t{txt_ty}", ";", t=9).splitlines():
        v = l.split("\t")
        if len(v) == 3 and re.sub(r"^\w+://|/.*$", "", v[1]) not in usadas and not any(c["uri"] == v[1] for c in salida):
            salida.append({"nombre": v[0], "uri": v[1], "modelo": v[2]})
    return salida


# ---- Fuentes --------------------------------------------------------------------------------------------------
def fuentes():
    f = {}
    for l in orden("fc-list", "--format", "%{family[0]}\t%{style[0]}\t%{file}\t%{variable}\t%{spacing}\n").splitlines():
        v = l.split("\t")
        if len(v) < 5 or not v[0] or v[0].startswith("."):
            continue
        d = f.setdefault(v[0], {"n": v[0], "e": [], "a": [], "mia": True, "var": False, "mono": v[4] == "100"})
        if v[1] and v[1] not in d["e"]:
            d["e"].append(v[1])
        if v[2] not in d["a"]:
            d["a"].append(v[2])
        d["var"] = d["var"] or v[3] == "True"
        d["mia"] = d["mia"] and v[2].startswith((f"{CASA}/.local/share/fonts/", f"{CASA}/.fonts/"))
    return sorted(f.values(), key=lambda d: d["n"].lower())


if __name__ == "__main__":
    que = {"dispositivos": dispositivos, "eventos": eventos, "impresoras": impresoras, "cerca": cerca, "fuentes": fuentes}.get(sys.argv[1] if len(sys.argv) > 1 else "")
    if not que:
        sys.exit("orden desconocida")
    print(json.dumps(que(*sys.argv[2:3]), separators=(",", ":"), ensure_ascii=False))
