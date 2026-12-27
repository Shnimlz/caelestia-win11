#!/usr/bin/env python3
"""Lee y guarda texto para el Bloc de notas sin estropearlo: conserva la codificación y los fines de línea.

  archivo.py leer <archivo>                          {"texto","eol","cod","mtime"} en JSON
  archivo.py guardar <archivo> <CRLF|LF|CR> <cod>    el texto llega por la entrada
"""
import json
import os
import sys
import tempfile

BOM = {"UTF-8 con BOM": b"\xef\xbb\xbf", "UTF-16 LE": b"\xff\xfe", "UTF-16 BE": b"\xfe\xff"}
PY = {"UTF-8": "utf-8", "UTF-8 con BOM": "utf-8", "UTF-16 LE": "utf-16-le", "UTF-16 BE": "utf-16-be", "ANSI": "cp1252"}
FIN = {"CRLF": "\r\n", "LF": "\n", "CR": "\r"}


def leer(f):
    if os.path.getsize(f) > 30 << 20:
        sys.exit("grande")
    with open(f, "rb") as x:
        b = x.read()
    cod = next((c for c, m in BOM.items() if b.startswith(m)), None)
    if cod:
        t = b[len(BOM[cod]):].decode(PY[cod], "replace")
    elif b"\0" in b[:4096]:
        sys.exit("binario")
    else:
        try:
            cod, t = "UTF-8", b.decode()
        except UnicodeDecodeError:
            cod, t = "ANSI", b.decode("cp1252", "replace")
    eol = "CRLF" if "\r\n" in t else "CR" if "\r" in t and "\n" not in t else "LF"
    return {"texto": t.replace("\r\n", "\n").replace("\r", "\n"), "eol": eol, "cod": cod, "mtime": os.path.getmtime(f)}


def guardar(f, eol, cod):
    t = sys.stdin.buffer.read().decode()
    b = BOM.get(cod, b"") + t.replace("\n", FIN[eol]).encode(PY[cod])  # si no cabe en ANSI, falla antes de tocar nada
    f = os.path.realpath(f)
    modo = os.stat(f).st_mode & 0o7777 if os.path.exists(f) else 0o666 & ~os.umask(0)
    if os.path.exists(f) and not os.access(f, os.W_OK):
        raise PermissionError(f)
    # Aparte y de golpe: si se va la luz a mitad, el archivo anterior sigue entero
    d, tmp = tempfile.mkstemp(dir=os.path.dirname(f), prefix=".notas-")
    try:
        with os.fdopen(d, "wb") as x:
            x.write(b)
            x.flush()
            os.fsync(x.fileno())
        os.chmod(tmp, modo)
        os.replace(tmp, f)
    except BaseException:
        os.unlink(tmp)
        raise
    return {"mtime": os.path.getmtime(f)}


if __name__ == "__main__":
    try:
        r = {"leer": leer, "guardar": guardar}[sys.argv[1]](*sys.argv[2:])
    except UnicodeEncodeError:
        sys.exit("no-cabe")
    except PermissionError:
        sys.exit("permiso")
    except OSError as e:
        sys.exit(e.strerror)
    json.dump(r, sys.stdout, ensure_ascii=False)
