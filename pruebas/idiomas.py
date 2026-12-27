#!/usr/bin/env python3
"""Comprueba los paquetes de idioma: que no falte ningún texto y que cuadren sus huecos (%1), saltos y letras de acceso.

  idiomas.py            comprueba; sale con 1 si hay algo mal
  idiomas.py faltan en  escribe los textos que le faltan a un idioma, listos para traducir
  idiomas.py indice     el índice que se publica (JSON)
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
QML = [RAIZ / "config/quickshell/caelestia", RAIZ / "local/share/caelestia/plugins/shni-aero"]


def literal(s, i):
    j = i + 1
    while s[j] != '"':
        j += 2 if s[j] == "\\" else 1
    return json.loads(s[i:j + 1].replace("\\'", "'")), j + 1


def usados():
    """Los textos en español de L10n.t("…") y L10n.n(cuántos, "uno", "varios")."""
    out = {}
    for raiz in QML:
        for p in sorted(raiz.rglob("*.qml")):
            s = p.read_text()
            for m in re.finditer(r'L10n\.t\(\s*(?=")', s):
                out.setdefault(literal(s, m.end())[0], p.name)
            for m in re.finditer(r"L10n\.n\(", s):
                j, hondo, van = m.end(), 1, 0
                while hondo and van < 2:
                    if s[j] == '"':
                        t, j = literal(s, j)
                        out.setdefault(t, p.name)
                        van += 1
                        continue
                    hondo += (s[j] == "(") - (s[j] == ")")
                    j += 1
    return out


def huecos(t):
    return sorted(re.findall(r"%\d", t))


def accesos(t):  # «&Abrir»: la letra que lo pulsa. «Red & Internet» no cuenta.
    return len(re.findall(r"&(?=\w)", t))


def main():
    textos, mal = usados(), []
    packs = {f.stem: json.loads(f.read_text()) for f in sorted((RAIZ / "idiomas").glob("*.json"))}
    if sys.argv[1:2] == ["faltan"]:
        json.dump({t: "" for t in sorted(textos) if t not in packs.get(sys.argv[2], {}).get("dots", {})}, sys.stdout, ensure_ascii=False, indent=1)
        return 0
    if sys.argv[1:2] == ["indice"]:
        json.dump([{"codigo": p["codigo"], "nombre": p["nombre"], "version": p["version"], "paquetes": p["paquetes"], "dots": len(p["dots"]), "shell": len(p["shell"])} for p in packs.values()], sys.stdout, ensure_ascii=False)
        return 0
    for c, p in packs.items():
        if p.get("codigo") != c or not re.fullmatch(r"\d{4}\.\d\d\.\d\d(\.\d+)?", p.get("version", "")):
            mal.append(f"{c}: código o versión no válidos")
        for a, b in p["dots"].items():
            if huecos(a) != huecos(b) or a.count("\n") != b.count("\n") or accesos(a) != accesos(b):
                mal.append(f"{c}: no cuadra «{a}» → «{b}»")
        for a, b in p["shell"].items():
            for x in b if isinstance(b, list) else [b]:
                if huecos(x) not in (huecos(a), huecos(a.rsplit("|", 1)[0])):
                    mal.append(f"{c}: no cuadra «{a}» → «{x}»")
        if c == "es":
            continue
        falta = [t for t in textos if not p["dots"].get(t)]
        # Al inglés recurren los demás idiomas cuando les falta algo, así que tiene que estar entero
        (mal if c == "en" else []).extend(f"{c}: falta «{t}» ({textos[t]})" for t in falta)
        print(f"{c}: {len(textos) - len(falta)} de {len(textos)} textos, {len([t for t in p['dots'] if t not in textos])} de más")
    print(*mal[:40], sep="\n")
    return bool(mal)


sys.exit(main())
