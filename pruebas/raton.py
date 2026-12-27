#!/usr/bin/env python3
"""Prueba raton.py contra un mouse simulado: leer, escribir, no confirmar y no entender."""
import importlib.util
import pathlib

f = pathlib.Path(__file__).resolve().parent.parent / "config/quickshell/caelestia/modules/nexus/raton.py"
s = importlib.util.spec_from_file_location("raton", f)
m = importlib.util.module_from_spec(s)
s.loader.exec_module(m)


class Falso(m.Raton):
    def __init__(self):
        self.mem, self.abierto, self.sordo, self.pedido = bytearray(0x600), False, None, None
        for d in m.PERFILES:
            self.mem[d:d + 32] = bytes([1, 0] + [1, 11, 0, 0, 0, 0] * 5)
        for d in m.HERCIOS:
            self.mem[d] = 1

    def manda(self, b, largo):
        orden, dir = b[1], b[2] | b[3] << 8 if len(b) > 3 else 0
        if orden == 0xF5:
            self.abierto = b[2] == 0
        assert self.abierto or orden == 0xF5, "orden fuera de sesión"
        if orden == 0xF2:
            self.pedido = b[:8]
        if orden == 0xF3 and dir != self.sordo:
            self.mem[dir:dir + b[4]] = bytes(b[8:8 + b[4]])

    def recibe(self, informe, largo):
        d, n = self.pedido[2] | self.pedido[3] << 8, self.pedido[4]
        return (bytes(self.pedido) + self.mem[d:d + n]).ljust(largo, b"\0")


def falla(que, g):
    try:
        g()
    except m.Fallo as e:
        assert str(e) == que, e
    else:
        raise AssertionError(f"no falló: {que}")


r = Falso()
p = {"perfil": 2, "activa": 3, "hz": 500, "etapas": [[1, 9], [0, 23], [1, 47], [1, 300], [1, 95]]}
with r:
    assert m.entiende(m.leer(r))["perfiles"][0] == {"activa": 1, "hz": 1000, "etapas": [[1, 11]] * 5}
    m.poner(r, p)
    d = m.entiende(m.leer(r))["perfiles"]
    assert d[2] == {"activa": 3, "hz": 500, "etapas": p["etapas"]} and d[1]["etapas"] == [[1, 11]] * 5
    r.sordo = m.PERFILES[0] + 8  # un registro que no se deja escribir: vuelve todo
    antes = bytes(r.mem)
    falla("no-confirmado", lambda: m.poner(r, {**p, "perfil": 0}))
    assert bytes(r.mem) == antes
    for mal in ({"perfil": 7}, {"hz": 333}, {"activa": 1}, {"etapas": [[1, 0]] * 5}):
        falla("no-valido", lambda: m.poner(r, {**p, **mal}))
    r.mem[m.HERCIOS[4]] = 77
    antes = bytes(r.mem)
    falla("incompatible", lambda: m.poner(r, p))
    assert bytes(r.mem) == antes
assert not r.abierto
print("raton.py: bien")
