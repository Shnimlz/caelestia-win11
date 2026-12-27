#!/usr/bin/env python3
"""Datos de red para Configuración, en JSON. Solo lee y no necesita permisos.

Uso: red.py adaptadores | conexiones | diagnostico
"""
import json
import os
import re
import socket
import struct
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor


def lee(ruta, defecto=""):
    try:
        with open(ruta) as f:
            return f.read().strip()
    except OSError:
        return defecto


def orden(*args, t=6):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=t, env={**os.environ, "LC_ALL": "C"})
        return r.returncode, r.stdout
    except (OSError, subprocess.SubprocessError):
        return 1, ""


def de_json(*args, defecto=None):
    try:
        return json.loads(orden(*args)[1])
    except ValueError:
        return defecto


def gestor():
    for g in ("NetworkManager", "systemd-networkd", "iwd", "dhcpcd", "connman"):
        if orden("systemctl", "is-active", "--quiet", g)[0] == 0:
            return g
    return ""


def adaptadores():
    rutas = de_json("ip", "-j", "route", "show", "default", defecto=[]) or []
    rutas6 = de_json("ip", "-j", "-6", "route", "show", "default", defecto=[]) or []
    g = gestor()
    dns = {}
    for l in orden("resolvectl", "dns")[1].splitlines():
        m = re.match(r"Link \d+ \((.+?)\): ?(.*)", l)
        if m:
            dns[m[1]] = m[2].split()
    dot = {}
    for l in orden("resolvectl", "dnsovertls")[1].splitlines():
        m = re.match(r"Link \d+ \((.+?)\): ?(\S+)", l)
        if m:
            dot[m[1]] = m[2]
    if not dns:
        comunes = [l.split()[1] for l in lee("/etc/resolv.conf").splitlines() if l.startswith("nameserver")]
        dns = {r["dev"]: comunes for r in rutas}
    lista = []
    for a in de_json("ip", "-j", "-s", "addr", defecto=[]) or []:
        n = a["ifname"]
        if n == "lo" or re.match(r"(veth|docker|br-|virbr)", n):
            continue
        base = f"/sys/class/net/{n}"
        fisico = os.path.exists(f"{base}/device")
        wifi = os.path.isdir(f"{base}/wireless")
        d = {"driver": os.path.basename(os.path.realpath(f"{base}/device/driver")) if fisico else "", "modelo": "", "marca": ""}
        manual, metodo = False, ""
        if g == "systemd-networkd":
            e = de_json("networkctl", "status", n, "--json=short", "--no-pager", defecto={}) or {}
            d.update(modelo=e.get("Model") or "", marca=e.get("Vendor") or "")
            metodo = e.get("NetworkFile") or ""
            manual = any(x.endswith("90-configuracion.conf") for x in e.get("NetworkFileDropins") or [])
        elif fisico:
            p = dict(l.split("=", 1) for l in orden("udevadm", "info", "-q", "property", base)[1].splitlines() if "=" in l)
            d.update(modelo=p.get("ID_MODEL_FROM_DATABASE", ""), marca=p.get("ID_VENDOR_FROM_DATABASE", ""))
        st = a.get("stats64") or a.get("stats") or {}
        vel = lee(f"{base}/speed", "-1")
        lista.append({
            "name": n, "tipo": "wifi" if wifi else "ethernet" if fisico else "vpn" if re.match(r"(tailscale|wg|tun|tap|ppp|proton|nord)", n) else "virtual",
            "arriba": "UP" in a.get("flags", []), "portadora": lee(f"{base}/carrier", "0") == "1", "mac": a.get("address", ""), "mtu": a.get("mtu", 0),
            "vel": int(vel) if vel.lstrip("-").isdigit() and int(vel) > 0 else 0, "duplex": lee(f"{base}/duplex") if fisico and not wifi else "",
            "ip4": [f'{i["local"]}/{i["prefixlen"]}' for i in a.get("addr_info", []) if i["family"] == "inet"],
            "ip6": [f'{i["local"]}/{i["prefixlen"]}' for i in a.get("addr_info", []) if i["family"] == "inet6" and i["scope"] == "global"],
            "local6": next((i["local"] for i in a.get("addr_info", []) if i["family"] == "inet6" and i["scope"] == "link"), ""),
            "dhcp": any(i.get("dynamic") for i in a.get("addr_info", []) if i["family"] == "inet"),
            "gw4": next((r.get("gateway", "") for r in rutas if r["dev"] == n), ""), "gw6": next((r.get("gateway", "") for r in rutas6 if r["dev"] == n), ""),
            "dns": dns.get(n, []), "dot": dot.get(n, ""), "manual": manual, "archivo": metodo,
            "rx": st.get("rx", {}).get("bytes", 0), "tx": st.get("tx", {}).get("bytes", 0),
            "errores": st.get("rx", {}).get("errors", 0) + st.get("tx", {}).get("errors", 0), **d,
        })
    principal = rutas[0]["dev"] if rutas else ""
    lista.sort(key=lambda a: (a["name"] != principal, not a["ip4"], a["tipo"] == "virtual", a["name"]))
    return {"gestor": g, "principal": principal, "resuelve": bool(orden("systemctl", "is-active", "--quiet", "systemd-resolved")[0] == 0), "lista": lista}


# ---- Conexiones: de /proc, sin depender de `ss` ni de su módulo del kernel -------------------------------
ESTADOS = {"01": "establecida", "02": "abriendo", "03": "abriendo", "04": "cerrando", "05": "cerrando", "06": "espera", "08": "cerrando", "09": "cerrando", "0A": "escucha", "0B": "cerrando"}


def direccion(texto):
    ip, puerto = texto.split(":")
    if len(ip) == 8:
        ip = socket.inet_ntoa(struct.pack("<I", int(ip, 16)))
    else:
        ip = socket.inet_ntop(socket.AF_INET6, b"".join(struct.pack("<I", int(ip[i:i + 8], 16)) for i in range(0, 32, 8)))
        ip = ip.removeprefix("::ffff:")
    return ip, int(puerto, 16)


def conexiones():
    dueños = {}
    for p in os.listdir("/proc"):
        if not p.isdigit():
            continue
        try:
            for f in os.listdir(f"/proc/{p}/fd"):
                e = os.readlink(f"/proc/{p}/fd/{f}")
                if e.startswith("socket:["):
                    dueños[e[8:-1]] = (int(p), lee(f"/proc/{p}/comm"))
        except OSError:
            continue
    salida = {}
    for proto in ("tcp", "tcp6", "udp", "udp6"):
        for l in lee(f"/proc/net/{proto}").splitlines()[1:]:
            v = l.split()
            (ip, puerto), (rip, rpuerto) = direccion(v[1]), direccion(v[2])
            estado = ESTADOS.get(v[3], "") if proto[0] == "t" else "establecida" if rpuerto else "escucha"
            if estado in ("espera", "cerrando", ""):
                continue
            pid, nombre = dueños.get(v[9], (0, ""))
            c = (proto[:3], estado, puerto if estado == "escucha" else 0, rip, rpuerto, pid)
            fila = salida.setdefault(c, {"proto": proto[:3].upper(), "estado": estado, "ip": ip, "puerto": puerto, "rip": rip, "rpuerto": rpuerto,
                                        "pid": pid, "nombre": nombre, "uid": int(v[7]), "n": 0, "local": ip.startswith("127.") or ip == "::1"})
            fila["n"] += 1
            fila["local"] = fila["local"] and (ip.startswith("127.") or ip == "::1")
    return sorted(salida.values(), key=lambda f: (f["estado"] != "escucha", f["nombre"].lower(), f["puerto"]))


# ---- Diagnóstico ------------------------------------------------------------------------------------------
def ping(ip, n=4):
    r, t = orden("ping", "-n", "-c", str(n), "-i", "0.25", "-W", "2", ip, t=12)
    perdida = re.search(r"([\d.]+)% packet loss", t)
    media = re.search(r"= [\d.]+/([\d.]+)/", t)
    return {"ok": r == 0, "ms": float(media[1]) if media else 0, "perdida": float(perdida[1]) if perdida else 100}


def resuelve(nombre):
    t = time.monotonic()
    try:
        ips = {i[4][0] for i in socket.getaddrinfo(nombre, 443, proto=socket.IPPROTO_TCP)}
        return {"ok": True, "ms": round((time.monotonic() - t) * 1000, 1), "ips": sorted(ips)[:3]}
    except OSError:
        return {"ok": False, "ms": 0, "ips": []}


def portal():
    """Un portal cautivo responde otra cosa donde debería haber un 204 vacío."""
    r, t = orden("curl", "-s", "-o", "/dev/null", "-m", "6", "-w", "%{http_code}", "http://connectivitycheck.gstatic.com/generate_204", t=8)
    return {"ok": t == "204", "codigo": t}


def diagnostico():
    a = adaptadores()
    p = next((x for x in a["lista"] if x["name"] == a["principal"]), None)
    con4 = bool(p and p["ip4"])
    with ThreadPoolExecutor(6) as e:
        tareas = {
            "puerta": e.submit(ping, p["gw4"]) if p and p["gw4"] else None,
            "internet": e.submit(ping, "1.1.1.1"), "ipv6": e.submit(ping, "2606:4700:4700::1111", 2),
            "dns": e.submit(resuelve, "archlinux.org"), "portal": e.submit(portal),
        }
        r = {k: f.result() if f else {"ok": False, "ms": 0, "perdida": 100} for k, f in tareas.items()}
    return {"adaptador": {"ok": bool(p and p["portadora"]), "name": p["name"] if p else "", "vel": p["vel"] if p else 0},
            "direccion": {"ok": con4 and not p["ip4"][0].startswith("169.254."), "ip": p["ip4"][0] if con4 else "", "gw": p["gw4"] if p else ""}, **r}


if __name__ == "__main__":
    que = {"adaptadores": adaptadores, "conexiones": conexiones, "diagnostico": diagnostico}.get(sys.argv[1] if len(sys.argv) > 1 else "")
    if not que:
        sys.exit("orden desconocida")
    print(json.dumps(que(), separators=(",", ":"), ensure_ascii=False))
