#!/usr/bin/env python3
"""Comprueba los paquetes de idioma (XML de Qt Linguist): que no falte ningún texto y que cuadren sus huecos
(%1), saltos y letras de acceso.

  idiomas.py              comprueba; sale con 1 si hay algo mal
  idiomas.py faltan <f>   escribe los textos que le faltan a un paquete, como <message> para traducir
"""
import json
import pathlib
import re
import sys
import xml.etree.ElementTree as ET
from xml.sax.saxutils import escape

RAIZ = pathlib.Path(__file__).resolve().parent.parent
INGLES = RAIZ / "config/quickshell/caelestia/idiomas/en.xml"  # viene con los dots; a él se recurre cuando falta algo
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


def lee(f):
    """{parte: [(original, [traducciones])]}"""
    out = {}
    for c in ET.parse(f).getroot().iter("context"):
        out[c.findtext("name")] = [(m.findtext("source"), [x.text or "" for x in m.iter("numerusform")] or [m.findtext("translation") or ""]) for m in c.iter("message")]
    return out


def main():
    textos, mal = usados(), []
    if sys.argv[1:2] == ["faltan"]:
        hay = {a for a, _ in lee(sys.argv[2]).get("dots", [])}
        for t in sorted(set(textos) - hay):
            print(f"    <message>\n        <source>{escape(t)}</source>\n        <translation></translation>\n    </message>")
        return 0
    for f in [INGLES, *sorted((RAIZ / "idiomas").glob("*.xml"))]:
        partes = lee(f)
        for a, bs in [p for x in partes.values() for p in x]:
            for b in bs:
                if huecos(a) != huecos(b) or a.count("\n") != b.count("\n") or accesos(a) != accesos(b):
                    mal.append(f"{f.name}: no cuadra «{a}» → «{b}»")
        dots = dict(partes.get("dots", []))
        falta = [t for t in textos if not dots.get(t, [""])[0]]
        if f == INGLES:
            mal += [f"en: falta «{t}» ({textos[t]})" for t in falta]
        if f.stem != "es":  # el español es el del código
            print(f"{f.stem}: {len(textos) - len(falta)} de {len(textos)} textos, {len(set(dots) - set(textos))} de más")
    print(*mal[:40], sep="\n")
    return bool(mal)


sys.exit(main())
