#!/usr/bin/env python3
"""Cortafuegos (ufw) y servidor SSH para Configuración.

Corre como root (pkexec) mientras la página está abierta: la contraseña se pide una vez. Lee órdenes en JSON, una
por línea, y solo ejecuta las de ORDENES, con cada valor comprobado. Todas responden con el estado que queda.
"""
import ipaddress
import json
import os
import pathlib
import pwd
import re
import subprocess
import sys

SSHD = pathlib.Path("/etc/ssh/sshd_config.d/10-caelestia.conf")
USUARIO = pwd.getpwuid(int(os.environ.get("PKEXEC_UID", os.getuid())))


class Fallo(Exception):
    pass


def orden(*a, falla=True):
    r = subprocess.run(a, capture_output=True, text=True, errors="replace", timeout=60, stdin=subprocess.DEVNULL,
                       env={"PATH": os.environ["PATH"] if os.environ.get("CAELESTIA_PRUEBAS") else "/usr/bin", "LC_ALL": "C.UTF-8"})
    if falla and r.returncode:
        raise Fallo("\n".join(x for x in (r.stderr or r.stdout).splitlines() if not x.startswith("WARN: uid"))[-400:])
    return r.stdout


def uno(v, *valen):
    if v not in valen:
        raise Fallo("valor no válido")
    return v


def puerto(v):
    m = re.fullmatch(r"(\d{1,5})(?::(\d{1,5}))?", str(v))
    if not m or not all(0 < int(x) < 65536 for x in m.groups() if x) or m[2] and int(m[1]) >= int(m[2]):
        raise Fallo("puerto")
    return str(v)


# ---- Cortafuegos
def cortafuegos(_=None):
    if not os.path.exists("/usr/bin/ufw"):
        return {"hay": False}
    v = orden("ufw", "status", "verbose")
    d = re.search(r"Default: (\w+) \(incoming\), (\w+) \(outgoing\)", v)
    if not d:  # apagado no los dice: están en su configuración
        t = pathlib.Path("/etc/default/ufw").read_text()
        d = [None, *(re.search(rf'DEFAULT_{x}_POLICY="(\w+)"', t)[1].lower().replace("drop", "deny").replace("accept", "allow") for x in ("INPUT", "OUTPUT"))]
    reglas = []
    # «show added» las da también con el cortafuegos apagado, tal como se escribieron
    for linea in orden("ufw", "show", "added").splitlines():
        m = re.fullmatch(r"ufw (allow|deny|limit|reject)(?: (in|out))?(?: on \S+)? (.+)", linea)
        if m:
            c = re.search(r" comment '(.*)'$", m[3])
            r = m[3][:c.start()] if c else m[3]
            p = re.search(r"port (\S+)", r) or re.match(r"([\d:,]+)(?=/|$)", r)
            pr = re.search(r"proto (\w+)", r) or re.search(r"/(tcp|udp)", r)
            de = re.search(r"from (\S+)", r)
            reglas.append({"accion": m[1], "sale": m[2] == "out", "puerto": p[1] if p else "", "proto": pr[1] if pr else "",
                           "desde": de[1] if de and de[1] != "any" else "", "nota": c[1] if c else "", "texto": linea[4:]})
    return {"hay": True, "activo": "Status: active" in v, "entrada": d[1], "salida": d[2],
            "registro": (re.search(r"Logging: (?:on \((\w+)\)|(off))", v) or [None, "low", None])[1] or "off", "reglas": reglas}


def red_local():
    """La red de casa, para abrir algo solo a ella."""
    for r in json.loads(orden("ip", "-j", "-4", "route", "show", "scope", "link") or "[]"):
        if r.get("dst", "").count("/") and not r["dev"].startswith(("tailscale", "docker", "virbr", "wg")):
            return r["dst"]
    raise Fallo("sin-red")


def encender(p):
    if p["valor"]:
        if cortafuegos()["entrada"] == "allow":  # encendido así no pararía nada
            orden("ufw", "default", "deny", "incoming")
        orden("ufw", "--force", "enable")
        orden("systemctl", "enable", "ufw.service", falla=False)
    else:
        orden("ufw", "disable")


def politica(p):
    orden("ufw", "default", uno(p["valor"], "allow", "deny", "reject"), uno(p["sentido"], "incoming", "outgoing"))


def registro(p):
    orden("ufw", "logging", uno(p["valor"], "off", "low", "medium", "high"))


def regla(p):
    desde = p.get("desde") or "any"
    if desde == "local":
        desde = red_local()
    elif desde != "any":
        try:
            desde = str(ipaddress.ip_network(desde, strict=False))
        except ValueError:
            raise Fallo("direccion")
    nota = re.sub(r"[^\w .:()-]", "", p.get("nota") or "")[:60]
    for linea in p["puertos"]:  # «22/tcp», «1714:1764/udp»
        num, _, proto = linea.partition("/")
        for pr in [uno(proto, "tcp", "udp")] if proto else ["tcp", "udp"]:
            orden("ufw", uno(p["accion"], "allow", "deny", "limit", "reject"), uno(p.get("sentido", "in"), "in", "out"), "proto", pr,
                  "from", desde, "to", "any", "port", puerto(num), *(["comment", nota] if nota else []))


def borrar(p):
    # Solo se puede borrar lo que ufw dice que hay
    hay = [r["texto"] for r in cortafuegos()["reglas"]]
    for t in p["textos"]:
        if t not in hay:
            raise Fallo("no existe")
        orden("ufw", "--force", "delete", *re.sub(r" comment '.*'$", "", t).split())


# ---- SSH
def ssh(_=None):
    if not os.path.exists("/usr/bin/sshd"):
        return {"hay": False}
    if not any(pathlib.Path("/etc/ssh").glob("ssh_host_*_key")):
        orden("ssh-keygen", "-A")
    c = {k.lower(): v for k, v in (x.split(" ", 1) for x in orden("sshd", "-T").splitlines() if " " in x)}
    huella = orden("ssh-keygen", "-lf", "/etc/ssh/ssh_host_ed25519_key.pub", falla=False).split(" ")
    llaves = pathlib.Path(USUARIO.pw_dir, ".ssh/authorized_keys")
    return {"hay": True, "activo": orden("systemctl", "is-active", "sshd", falla=False).strip() == "active",
            "arranque": orden("systemctl", "is-enabled", "sshd", falla=False).strip() == "enabled",
            "puerto": int(c["port"]), "clave": c["passwordauthentication"] == "yes" or c.get("kbdinteractiveauthentication") == "yes",
            "root": c["permitrootlogin"] != "no", "solo": c.get("allowusers", ""), "usuario": USUARIO.pw_name,
            "huella": huella[1] if len(huella) > 1 else "", "llaves": llaves.is_file() and any(x.strip() and not x.startswith("#") for x in llaves.read_text(errors="replace").splitlines()),
            "sesiones": [x for x in orden("who", falla=False).splitlines() if "(" in x and "(:" not in x and "tty" not in x]}


def ssh_encender(p):
    if p["valor"]:
        orden("ssh-keygen", "-A")
        orden("sshd", "-t")
        orden("systemctl", "enable", "--now", "sshd")
        abre_ssh(ssh()["puerto"])
    else:
        orden("systemctl", "disable", "--now", "sshd")
        abre_ssh(None)


def abre_ssh(n):
    """La regla del cortafuegos sigue al puerto de SSH. «limit» frena a quien prueba contraseñas."""
    c = cortafuegos()
    if not c["hay"]:
        return
    viejas = [r["texto"] for r in c["reglas"] if r["nota"] == "SSH (Caelestia)"]
    if viejas:
        borrar({"textos": viejas})
    if n:
        regla({"accion": "limit", "puertos": [f"{n}/tcp"], "nota": "SSH (Caelestia)"})


def ssh_poner(p):
    n = puerto(p["puerto"])
    antes = ssh()
    if not p["clave"] and not antes["llaves"]:
        raise Fallo("sin-llave")  # nadie podría entrar
    texto = ("# Lo escribe Configuración (Privacidad y seguridad > SSH). Bórralo para volver a lo que venía.\n"
             f"Port {int(n)}\nPasswordAuthentication {'yes' if p['clave'] else 'no'}\nKbdInteractiveAuthentication {'yes' if p['clave'] else 'no'}\n"
             f"PermitRootLogin {'prohibit-password' if p['root'] else 'no'}\nPubkeyAuthentication yes\nMaxAuthTries 4\n"
             + (f"AllowUsers {USUARIO.pw_name}\n" if p["solo"] else ""))
    viejo = SSHD.read_text() if SSHD.exists() else None
    SSHD.parent.mkdir(exist_ok=True)
    SSHD.write_text(texto)
    try:
        orden("sshd", "-t")
        if ssh()["puerto"] != int(n):
            raise Fallo("otro-archivo")  # algo de sshd_config manda más
    except Fallo:
        SSHD.unlink() if viejo is None else SSHD.write_text(viejo)
        raise
    if antes["activo"]:
        orden("systemctl", "reload-or-restart", "sshd")
        abre_ssh(n)


ORDENES = {f.__name__: f for f in (cortafuegos, encender, politica, registro, regla, borrar, ssh, ssh_encender, ssh_poner)}


def main():
    if os.geteuid() and not os.environ.get("CAELESTIA_PRUEBAS"):
        sys.exit("hace falta ser root")
    for linea in sys.stdin:
        r = {"ok": True}
        try:
            p = json.loads(linea)
            r["que"] = p["que"]
            ORDENES[p["que"]](p)
        except Fallo as e:
            r.update(ok=False, error=str(e))
        except Exception as e:  # una orden mal hecha no cierra la sesión de administrador
            r.update(ok=False, error=f"{type(e).__name__}: {e}")
        try:
            r["datos"] = ssh() if str(r.get("que")).startswith("ssh") else cortafuegos()
        except Exception as e:
            r.update(ok=False, error=str(e))
        print(json.dumps(r, ensure_ascii=False), flush=True)


if __name__ == "__main__":
    main()
