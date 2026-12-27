#!/usr/bin/env python3
"""Añade traducciones a un paquete y le quita las que ya no se usan: traduce.py <paquete.xml> <original→traducción.json>"""
import json
import pathlib
import sys
from xml.sax.saxutils import escape

codigo = pathlib.Path(__file__).with_name("idiomas.py").read_text().replace("sys.exit(main())", "")
g = {"__file__": str(pathlib.Path(__file__).with_name("idiomas.py")), "__name__": "idiomas"}
exec(codigo, g)

f = pathlib.Path(sys.argv[1])
partes, usados = g["lee"](f), g["usados"]()
dots = {a: b[0] for a, b in partes.get("dots", [])} | json.loads(pathlib.Path(sys.argv[2]).read_text())
s = f.read_text()
i, j = s.index("    <name>dots</name>\n") + len("    <name>dots</name>\n"), s.index("</context>")
s = s[:i] + "".join(f"    <message>\n        <source>{escape(a)}</source>\n        <translation>{escape(b)}</translation>\n    </message>\n" for a, b in sorted(dots.items()) if a in usados) + s[j:]
f.write_text(s)
