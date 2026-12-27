#!/usr/bin/env python3
"""Medidor del administrador de tareas: una línea JSON por muestra, solo mientras la ventana está abierta.

Órdenes por la entrada estándar: `intervalo <ms>` (0 pausa) y `ya`. Solo lee; no necesita permisos, pero de los
procesos de otros usuarios el kernel no enseña ni el disco, ni la red, ni la GPU.
"""
import json
import os
import pwd
import re
import select
import subprocess
import sys
import time
from pathlib import Path

HZ = os.sysconf("SC_CLK_TCK")
PAGINA = os.sysconf("SC_PAGE_SIZE")
YO = os.getuid()
ARRANQUE = next(int(l.split()[1]) for l in open("/proc/stat") if l.startswith("btime"))


def lee(ruta, defecto=""):
    try:
        with open(ruta) as f:
            return f.read().strip()
    except (OSError, UnicodeDecodeError):
        return defecto


def entero(ruta, defecto=0):
    try:
        return int(lee(ruta) or defecto)
    except ValueError:
        return defecto


def orden(*args, t=4):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=t, env={**os.environ, "LC_ALL": "C"}).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


class Nombres(dict):
    def __missing__(self, uid):
        try:
            n = pwd.getpwuid(uid).pw_name
        except KeyError:
            n = str(uid)
        self[uid] = n
        return n


usuarios = Nombres()


# ---- Lo que no cambia -------------------------------------------------------------------------------
def ficha_cpu():
    d = {}
    try:
        def plano(filas):
            for c in filas:
                d[c["field"].rstrip(":")] = c.get("data") or ""
                plano(c.get("children", []))

        plano(json.loads(orden("lscpu", "-J"))["lscpu"])
    except (ValueError, KeyError):
        pass
    d = {re.sub(r"^(L\S+).*", r"\1", k): v for k, v in d.items()}

    def cache(nivel):
        # «192 KiB (6 instances)»
        return re.sub(r" \(.*", "", d.get(nivel, "")).replace("KiB", "KB").replace("MiB", "MB")

    l1 = 0
    for n in ("L1d", "L1i"):
        m = re.match(r"([\d.]+) KiB", d.get(n, ""))
        l1 += float(m[1]) if m else 0
    base = entero("/sys/devices/system/cpu/cpu0/cpufreq/base_frequency") / 1e6
    if not base:
        # CPPC da la frecuencia nominal en MHz; en AMD sin ella, el TSC corre a la velocidad de base
        base = entero("/sys/devices/system/cpu/cpu0/acpi_cppc/nominal_freq") / 1e3
    if not base:
        try:
            base = float(d.get("BogoMIPS", 0)) / 2000
        except ValueError:
            base = 0
    sockets = int(re.sub(r"\D", "", d.get("Socket(s)", "1")) or 1)
    nucleos = int(re.sub(r"\D", "", d.get("Core(s) per socket", "")) or os.cpu_count()) * sockets
    return {
        "nombre": d.get("Model name") or os.uname().machine, "base": round(base, 2), "sockets": sockets,
        "nucleos": nucleos, "logicos": os.cpu_count(), "virt": d.get("Virtualization", ""),
        "hipervisor": d.get("Hypervisor vendor", ""),
        "l1": f"{l1:g} KB" if l1 else "", "l2": cache("L2"), "l3": cache("L3"),
    }


def ficha_memoria():
    # systemd guarda en udev lo que la BIOS dice de los módulos; así no hace falta dmidecode ni root
    p = dict(l.split("=", 1) for l in orden("udevadm", "info", "-q", "property", "-p", "/sys/class/dmi/id").splitlines() if "=" in l)
    modulos = [i for i in range(16) if int(p.get(f"MEMORY_DEVICE_{i}_SIZE", 0) or 0) > 0]
    d = {"instalada": sum(int(p[f"MEMORY_DEVICE_{i}_SIZE"]) for i in modulos)}
    if modulos:
        i = modulos[0]
        d["velocidad"] = int(p.get(f"MEMORY_DEVICE_{i}_CONFIGURED_SPEED_MTS") or p.get(f"MEMORY_DEVICE_{i}_SPEED_MTS") or 0)
        d["tipo"] = p.get(f"MEMORY_DEVICE_{i}_TYPE", "")
        d["formato"] = p.get(f"MEMORY_DEVICE_{i}_FORM_FACTOR", "")
        d["ranuras"] = [len(modulos), int(p.get("MEMORY_ARRAY_NUM_DEVICES", 0) or len(modulos))]
    return d


def ficha_discos():
    salida = []
    try:
        discos = json.loads(orden("lsblk", "-J", "-b", "-o", "NAME,TYPE,MODEL,SIZE,ROTA,TRAN,MOUNTPOINTS"))["blockdevices"]
    except (ValueError, KeyError):
        return salida

    def montajes(n):
        m = [x for x in n.get("mountpoints") or [] if x]
        for h in n.get("children", []):
            m += montajes(h)
        return m

    for d in discos:
        if d["type"] != "disk" or re.match(r"(loop|zram|ram|sr|fd)", d["name"]) or not d["size"]:
            continue
        m = sorted(set(montajes(d)), key=len)
        salida.append({
            "id": d["name"], "modelo": (d.get("model") or d["name"]).strip(), "cap": d["size"], "montajes": m[:4],
            "tipo": "NVMe" if d["name"].startswith("nvme") else "HDD" if d.get("rota") else "SSD",
            "usb": d.get("tran") == "usb", "sistema": "/" in m, "swap": "[SWAP]" in m,
        })
    return sorted(salida, key=lambda d: (not d["sistema"], d["id"]))


def ficha_gpus():
    salida = []
    for tarjeta in sorted(Path("/sys/class/drm").glob("card[0-9]*")):
        if "-" in tarjeta.name:
            continue
        dev = tarjeta / "device"
        ranura = dev.resolve().name
        nombre = ""
        for l in orden("lspci", "-s", ranura).splitlines():
            nombre = re.sub(r" \(rev .*", "", l.split(": ", 1)[-1])
        corto = re.findall(r"\[([^\[\]]+)\]", nombre)
        marca = "AMD" if "AMD" in nombre else "NVIDIA" if "NVIDIA" in nombre else "Intel" if "Intel" in nombre else ""
        hw = next(iter(sorted((dev / "hwmon").glob("hwmon*"))), None) if (dev / "hwmon").is_dir() else None
        salida.append({
            "id": tarjeta.name, "ranura": ranura, "nombre": f"{marca} {corto[-1] if corto else nombre}".strip() or tarjeta.name,
            "driver": (dev / "driver").resolve().name, "vram": entero(dev / "mem_info_vram_total"),
            "gtt": entero(dev / "mem_info_gtt_total"), "_dev": dev, "_hw": hw,
        })
    return salida


# ---- Muestras -----------------------------------------------------------------------------------------
class Medidor:
    def __init__(self):
        self.t = 0
        self.cpu = {}
        self.proc = {}
        self.fijo = {}
        self.disco = {}
        self.red = {}
        self.motor = {}
        self.sock = {}
        self.redproc = {}
        self.con_gpu = set()
        self.n = 0
        self.ss = True
        self.discos = ficha_discos()
        self.gpus = ficha_gpus()

    def ficha(self):
        return {"ficha": {
            "cpu": ficha_cpu(), "mem": ficha_memoria(), "discos": self.discos, "kernel": os.uname().release,
            "gpus": [{k: v for k, v in g.items() if k[0] != "_"} for g in self.gpus], "arranque": ARRANQUE,
        }}

    def mide_cpu(self):
        usos = []
        for l in open("/proc/stat"):
            if not l.startswith("cpu"):
                break
            nombre, *v = l.split()
            v = [int(x) for x in v[:8]]
            total, libre, nucleo = sum(v), v[3] + v[4], v[2] + v[5] + v[6]
            t0, l0, k0 = self.cpu.get(nombre, (total, libre, nucleo))
            self.cpu[nombre] = (total, libre, nucleo)
            d = total - t0
            usos.append((round(100 * (d - (libre - l0)) / d, 1), round(100 * (nucleo - k0) / d, 1)) if d > 0 else (0, 0))
        mhz = [entero(p) for p in Path("/sys/devices/system/cpu").glob("cpu[0-9]*/cpufreq/scaling_cur_freq")]
        temp = 0
        for h in Path("/sys/class/hwmon").glob("hwmon*"):
            if lee(h / "name") in ("k10temp", "coretemp", "zenpower", "cpu_thermal"):
                temp = entero(h / "temp1_input") / 1000
                break
        return {"uso": usos[0][0], "kernel": usos[0][1], "nucleos": [u[0] for u in usos[1:]], "nk": [u[1] for u in usos[1:]],
                "ghz": round(max(mhz) / 1e6, 2) if mhz else 0, "temp": round(temp), "activo": float(lee("/proc/uptime", "0").split()[0]),
                "fds": int(lee("/proc/sys/fs/file-nr", "0").split()[0])}

    def mide_mem(self):
        m = {l.split(":")[0]: int(l.split()[1]) * 1024 for l in open("/proc/meminfo")}
        z = 0
        for d in Path("/sys/block").glob("zram*"):
            v = lee(d / "mm_stat").split()
            z += int(v[2]) if len(v) > 2 else 0
        cache = m["Cached"] + m["Buffers"] + m.get("SReclaimable", 0) - m.get("Shmem", 0)
        return {"total": m["MemTotal"], "disp": m["MemAvailable"], "uso": m["MemTotal"] - m["MemAvailable"], "libre": m["MemFree"],
                "cache": max(0, cache), "sucia": m["Dirty"] + m["Writeback"], "conf": m["Committed_AS"],
                "limite": m["MemTotal"] + m["SwapTotal"], "swap": m["SwapTotal"], "swapuso": m["SwapTotal"] - m["SwapFree"],
                "zram": z, "slab": m["Slab"], "pag": m.get("SReclaimable", 0), "nopag": m.get("SUnreclaim", 0)}

    def mide_discos(self, dt):
        filas = {l.split()[2]: [int(x) for x in l.split()[3:14]] for l in open("/proc/diskstats")}
        salida = {}
        for d in self.discos:
            v = filas.get(d["id"])
            if not v:
                continue
            a = self.disco.get(d["id"], v)
            self.disco[d["id"]] = v
            ops = v[0] - a[0] + v[4] - a[4]
            salida[d["id"]] = {
                "act": min(100, round((v[9] - a[9]) / (dt * 10), 1)), "lee": max(0, (v[2] - a[2]) * 512 / dt),
                "esc": max(0, (v[6] - a[6]) * 512 / dt), "resp": round((v[3] - a[3] + v[7] - a[7]) / ops, 1) if ops > 0 else 0,
            }
        return salida

    def mide_red(self, dt):
        salida = {}
        for l in open("/proc/net/dev").readlines()[2:]:
            nombre, resto = l.split(":", 1)
            nombre = nombre.strip()
            if re.match(r"(lo|veth|docker|br-|virbr)", nombre):
                continue
            v = resto.split()
            rx, tx = int(v[0]), int(v[8])
            r0, t0 = self.red.get(nombre, (rx, tx))
            self.red[nombre] = (rx, tx)
            salida[nombre] = {"baja": max(0, rx - r0) * 8 / dt, "sube": max(0, tx - t0) * 8 / dt, "rx": rx, "tx": tx,
                              "vel": max(0, entero(f"/sys/class/net/{nombre}/speed")), "on": lee(f"/sys/class/net/{nombre}/operstate") in ("up", "unknown"),
                              "wifi": os.path.isdir(f"/sys/class/net/{nombre}/wireless"), "virtual": not os.path.exists(f"/sys/class/net/{nombre}/device")}
        return salida

    def mide_gpus(self, dt, motores):
        salida = {}
        for g in self.gpus:
            dev, hw = g["_dev"], g["_hw"]
            reloj = 0
            m = re.search(r"(\d+)Mhz \*", lee(dev / "pp_dpm_sclk"))
            if m:
                reloj = int(m[1])
            uso = entero(dev / "gpu_busy_percent", -1)
            mot = motores.get(g["ranura"], {})
            salida[g["id"]] = {
                # El sensor da el valor de un instante y salta mucho; como Windows, cuenta el motor más ocupado
                "uso": round(max(mot.values()), 1) if mot else max(0, uso), "vram": entero(dev / "mem_info_vram_used"),
                "gtt": entero(dev / "mem_info_gtt_used"), "temp": round(entero(hw / "temp1_input") / 1000) if hw else 0,
                "vatios": round((entero(hw / "power1_average") or entero(hw / "power1_input")) / 1e6) if hw else 0, "mhz": reloj, "motores": mot,
            }
        return salida

    def gpu_de(self, pid, dt):
        """Nanosegundos de cada motor según los descriptores de /dev/dri; el kernel los da por cliente."""
        base = f"/proc/{pid}/fdinfo"
        total, motores, vram, vistos = {}, {}, 0, set()
        try:
            fds = [f for f in os.listdir(f"/proc/{pid}/fd") if os.readlink(f"/proc/{pid}/fd/{f}").startswith("/dev/dri/")]
        except OSError:
            return None
        for f in fds:
            campos = dict(l.split(":", 1) for l in lee(f"{base}/{f}").splitlines() if l.startswith("drm-"))
            cliente = campos.get("drm-client-id", "").strip()
            if not cliente or cliente in vistos:
                continue
            vistos.add(cliente)
            ranura = campos.get("drm-pdev", "").strip()
            vram += int((campos.get("drm-memory-vram") or campos.get("drm-total-vram0") or "0").split()[0]) * 1024
            for k, v in campos.items():
                if k.startswith("drm-engine-") and v.strip().endswith("ns"):
                    c = (ranura, k[11:])
                    total[c] = total.get(c, 0) + int(v.split()[0])
        antes = self.motor.get(pid, total)
        self.motor[pid] = total
        for c, ns in total.items():
            motores[c] = max(0, ns - antes.get(c, ns)) / (dt * 1e7)
        return motores, vram

    def red_por_proceso(self, dt):
        """Bytes de cada conexión TCP propia. UDP (QUIC, voz) no lleva cuenta y no aparece."""
        texto = orden("ss", "-tinpH", t=3)
        if not texto and self.n < 3:
            self.ss = bool(orden("ss", "-tnH", t=3)) and self.ss
        suma, nuevos, pids = {}, {}, []
        for l in texto.splitlines():
            if not l[:1].isspace():
                pids = [int(x) for x in re.findall(r"pid=(\d+)", l)]
                clave = " ".join(l.split()[3:5])
            elif pids:
                b = sum(int(x) for x in re.findall(r"bytes_(?:sent|received):(\d+)", l))
                nuevos[clave] = b
                d = b - self.sock.get(clave, b)
                suma[pids[0]] = suma.get(pids[0], 0) + max(0, d) * 8 / dt
        self.sock = nuevos
        self.redproc = suma

    def fija(self, pid, stat_nombre, ppid):
        try:
            uid = os.stat(f"/proc/{pid}").st_uid
        except OSError:
            return None
        try:
            exe = os.readlink(f"/proc/{pid}/exe").replace(" (deleted)", "")
        except OSError:
            exe = ""
        cmd = lee(f"/proc/{pid}/cmdline").replace("\0", " ").strip()
        # El kernel corta el nombre a 15 letras; si el ejecutable empieza igual, sirve entero
        nombre = stat_nombre
        largo = os.path.basename(exe) or os.path.basename(cmd.split(" ")[0])
        if len(stat_nombre) == 15 and largo.startswith(stat_nombre):
            nombre = largo
        return {"n": nombre, "u": usuarios[uid], "uid": uid, "exe": exe, "cmd": cmd[:400], "k": not cmd and (ppid == 2 or pid == 2)}

    def mide_procesos(self, dt):
        filas, vivos, hilos = [], set(), 0
        motores = {}
        nucleos = os.cpu_count()
        if self.n % 5 == 0:
            self.con_gpu = set()
        for d in os.listdir("/proc"):
            if not d.isdigit():
                continue
            pid = int(d)
            try:
                with open(f"/proc/{d}/stat", "rb") as f:
                    s = f.read().decode("utf-8", "replace")
                with open(f"/proc/{d}/statm", "rb") as f:
                    m = f.read().split()
            except OSError:
                continue
            fin = s.rindex(")")
            v = s[fin + 2:].split()
            nombre, inicio, ppid = s[s.index("(") + 1:fin], int(v[19]), int(v[1])
            vivos.add(pid)
            hilos += int(v[17])
            ticks = int(v[11]) + int(v[12])
            a = self.proc.get(pid)
            if not a or a[0] != inicio:
                a = (inicio, ticks, -1)
                self.fijo[pid] = self.fija(pid, nombre, ppid)
            f = self.fijo.get(pid)
            if not f:
                continue
            if f["n"][:15] != nombre[:15] and self.n % 5 == 0: # exec: el proceso cambió de programa
                f = self.fijo[pid] = self.fija(pid, nombre, ppid) or f
            io = -1
            disco = 0
            if f["uid"] == YO:
                for l in lee(f"/proc/{d}/io").splitlines():
                    if l.startswith(("read_bytes", "write_bytes")):
                        io = max(io, 0) + int(l.split()[1])
                if io >= 0 and a[2] >= 0:
                    disco = max(0, io - a[2]) / dt
            self.proc[pid] = (inicio, ticks, io)
            gpu, motor, vram = 0, "", 0
            if f["uid"] == YO and (pid in self.con_gpu or self.n % 5 == 0):
                g = self.gpu_de(pid, dt)
                if g and (g[0] or g[1]):
                    self.con_gpu.add(pid)
                    vram = g[1]
                    for (ranura, k), x in g[0].items():
                        motores.setdefault(ranura, {}).setdefault(k, 0)
                        motores[ranura][k] = motores[ranura][k] + x
                        if x > gpu:
                            gpu, motor = x, k
            filas.append({
                "p": pid, "pp": ppid, "s": v[0], "c": round(100 * (ticks - a[1]) / HZ / dt / nucleos, 1),
                "m": max(0, int(m[1]) - int(m[2])) * PAGINA, "d": round(disco), "r": round(self.redproc.get(pid, 0)),
                "g": round(min(100, gpu), 1), "gm": motor, "gv": vram, "h": int(v[17]), "ni": int(v[16]), "idle": int(v[38]) == 5, "t": ticks / HZ, "i": inicio,
            })
        for pid in [p for p in self.proc if p not in vivos]:
            self.proc.pop(pid, None)
            self.fijo.pop(pid, None)
            self.motor.pop(pid, None)
        return filas, hilos, {r: {k: round(min(100, x), 1) for k, x in m.items()} for r, m in motores.items()}

    def muestra(self, enviados):
        ahora = time.monotonic()
        dt = max(0.05, ahora - self.t) if self.t else 1
        self.t = ahora
        cpu, mem, discos, red = self.mide_cpu(), self.mide_mem(), self.mide_discos(dt), self.mide_red(dt)
        if self.n % 2 == 0:
            self.red_por_proceso(dt * (2 if self.n else 1))
        procs, hilos, motores = self.mide_procesos(dt)
        cpu["procs"], cpu["hilos"] = len(procs), hilos
        # Nombre, ruta y demás solo viajan la primera vez que se ve el proceso
        nuevos = {}
        for f in procs:
            clave = (f["p"], self.fijo[f["p"]]["n"], f["i"])
            if clave not in enviados:
                enviados.add(clave)
                nuevos[f["p"]] = self.fijo[f["p"]]
        self.n += 1
        return {"cpu": cpu, "mem": mem, "discos": discos, "red": red, "gpus": self.mide_gpus(dt, motores),
                "procs": procs, "nuevos": nuevos, "redproc": self.ss}


def main():
    m = Medidor()
    print(json.dumps(m.ficha(), separators=(",", ":")), flush=True)
    enviados = set()
    m.muestra(set()) # la primera solo sirve de referencia para las diferencias
    m.n = 0
    intervalo = float(sys.argv[1]) / 1000 if len(sys.argv) > 1 else 1
    siguiente = time.monotonic() + 0.25
    resto = ""
    while True:
        espera = max(0, siguiente - time.monotonic()) if intervalo else None
        if select.select([sys.stdin], [], [], espera)[0]:
            trozo = os.read(0, 4096).decode()
            if not trozo:
                return # se cerró la ventana
            *lineas, resto = (resto + trozo).split("\n")
            for l in lineas:
                if l.startswith("intervalo "):
                    intervalo = float(l.split()[1]) / 1000
                    siguiente = time.monotonic() + (0.1 if intervalo else 0)
                elif l == "ya":
                    siguiente = 0
                    print(json.dumps(m.muestra(enviados), separators=(",", ":")), flush=True)
            continue
        print(json.dumps(m.muestra(enviados), separators=(",", ":")), flush=True)
        siguiente = time.monotonic() + intervalo


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
