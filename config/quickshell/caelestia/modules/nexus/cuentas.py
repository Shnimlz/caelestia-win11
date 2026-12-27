#!/usr/bin/env python3
"""Cuentas de usuario con AccountsService: el permiso lo pide el sistema (polkit) y no hace falta terminal.

  cuentas.py contrasena <usuario>              lee la contraseña nueva por la entrada
  cuentas.py crear <usuario> <nombre> <admin>  crea la cuenta y lee su contraseña por la entrada
  cuentas.py tipo <usuario> <admin>            la hace administradora (1) o estándar (0)
  cuentas.py quitar <usuario> <archivos>       la quita; con 1, también su carpeta

Salida 3: se canceló el permiso. La contraseña no pasa nunca por la línea de órdenes, que otros pueden ver.
"""
import re
import subprocess
import sys

from gi.repository import Gio, GLib

BUS = "org.freedesktop.Accounts"


def llama(ruta, metodo, firma="()", *args, interfaz=BUS):
    return Gio.bus_get_sync(Gio.BusType.SYSTEM).call_sync(
        BUS, ruta, interfaz, metodo, GLib.Variant(firma, args), None,
        Gio.DBusCallFlags.ALLOW_INTERACTIVE_AUTHORIZATION, 180000, None).unpack()


def usuario(nombre):
    return llama("/org/freedesktop/Accounts", "FindUserByName", "(s)", nombre)[0]


def pon(ruta, clave):
    r = subprocess.run(["openssl", "passwd", "-6", "-stdin"], input=clave + "\n", capture_output=True, text=True, check=True)
    llama(ruta, "SetPassword", "(ss)", r.stdout.strip(), "", interfaz=BUS + ".User")


def main(a):
    if len(a) < 2 or not re.fullmatch(r"[a-z_][a-z0-9_-]{0,31}", a[1]):
        sys.exit(__doc__)
    que, quien = a[:2]
    if que in ("contrasena", "crear"):
        clave = sys.stdin.readline().rstrip("\n")
        if not clave:
            sys.exit("falta la contraseña")
    if que == "contrasena":
        pon(usuario(quien), clave)
    elif que == "crear":
        pon(llama("/org/freedesktop/Accounts", "CreateUser", "(ssi)", quien, a[2], int(a[3] == "1"))[0], clave)
    elif que == "tipo":
        llama(usuario(quien), "SetAccountType", "(i)", int(a[2] == "1"), interfaz=BUS + ".User")
    elif que == "quitar":
        uid = Gio.bus_get_sync(Gio.BusType.SYSTEM).call_sync(
            BUS, usuario(quien), "org.freedesktop.DBus.Properties", "Get", GLib.Variant("(ss)", (BUS + ".User", "Uid")), None, 0, 5000, None).unpack()[0]
        llama("/org/freedesktop/Accounts", "DeleteUser", "(xb)", uid, a[2] == "1")
    else:
        sys.exit(__doc__)


try:
    main(sys.argv[1:])
except GLib.Error as e:
    print(Gio.DBusError.strip_remote_error(e) and e.message, file=sys.stderr)
    sys.exit(3 if re.search(r"NotAuthorized|PermissionDenied|Not authorized|dismissed", str(e) + e.message) else 1)
