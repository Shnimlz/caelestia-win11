#!/usr/bin/env python3
"""Prueba raton.py contra dos mouse simulados, uno con la memoria de un M612 de verdad: leer, escribir, no
confirmar, no entender y volver atrás."""
import base64
import importlib.util
import pathlib
import tempfile
import zlib

f = pathlib.Path(__file__).resolve().parent.parent / "config/quickshell/caelestia/modules/nexus/raton.py"
s = importlib.util.spec_from_file_location("raton", f)
m = importlib.util.module_from_spec(s)
s.loader.exec_module(m)


M612 = zlib.decompress(base64.b85decode('c-qxaOA5j;6rAKGP+ar^U3iL~qbG1Ly@9*L&%z(L6%U(^X@vSKh`Pu;W+r(r4~76^m@gD=1yX{z>siN|vS(qSN|c;dsHin+YJ-N_qD9=i*C8hG)FrthPncmtUz0m>OI`}#NZ*r(!Db*{Wqy1&4h#8V{<D`q=ePX#yz=Juzb31^-y-x9D<lo?=W+ZTQ^T=o3niYe3rXJJO>$+GxDWGno9SwN'))


class Falso(m.Raton):
    eco = 0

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
        cabeza = bytes(self.pedido[:3]) + bytes([self.eco or self.pedido[3]]) + bytes(self.pedido[4:8])
        return (cabeza + self.mem[d:d + n]).ljust(largo, b"\0")


def falla(que, g):
    try:
        g()
    except m.Fallo as e:
        assert str(e) == que, e
    else:
        raise AssertionError(f"no falló: {que}")


copias = tempfile.TemporaryDirectory()
m.COPIAS, m.busca = copias.name, lambda: ("", 0xFC61)
r = Falso()
p = {"perfil": 2, "activa": 3, "hz": 500, "etapas": [[1, 9], [0, 23], [1, 47], [1, 300], [1, 95]]}
with r:
    assert m.entiende(m.leer(r))["perfiles"][0] == {"activa": 1, "hz": 1000, "etapas": [[1, 11]] * 5, "botones": {}}
    m.poner(r, p)
    d = m.entiende(m.leer(r))["perfiles"]
    assert d[2] == {"activa": 3, "hz": 500, "etapas": p["etapas"], "botones": {}} and d[1]["etapas"] == [[1, 11]] * 5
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

pathlib.Path(m.respaldo()).unlink()
r = Falso()
r.eco, r.mem[:len(M612)] = 0x32, M612
with r:
    d = m.entiende(m.leer(r))
    assert d["perfil"] == 1 and d["perfiles"][1]["etapas"] == [[1, 14], [1, 27], [1, 53], [1, 79], [1, 106]]
    assert d["perfiles"][1]["botones"] == dict.fromkeys((3, 6, 7, 8, 9), False)
    m.boton(r, {"perfil": 1, "boton": 3, "equipo": True})
    assert r.mem[0x14E:0x152] == bytes([0x90, 0, 0x68, 0]) and m.entiende(m.leer(r))["perfiles"][1]["botones"][3]
    assert sum(a != b for a, b in zip(r.mem, M612)) == 3  # y nada más
    m.boton(r, {"perfil": 1, "boton": 3, "equipo": False})
    assert r.mem[:len(M612)] == M612
    falla("no-valido", lambda: m.boton(r, {"perfil": 1, "boton": 0, "equipo": True}))  # el clic izquierdo no se toca
    m.poner(r, {"perfil": 1, "activa": 2, "hz": 1000, "etapas": [[1, 14], [1, 27], [1, 60], [1, 79], [0, 300]]})
    assert r.mem[0x102 + 14:0x102 + 19] == bytes([1, 60, 0, 60, 0]) and r.mem[0x102 + 26:0x102 + 31] == bytes([0, 44, 1, 44, 1])  # los dos ejes
    m.boton(r, {"perfil": 0, "boton": 7, "equipo": True})
    m.restaurar(r)
    assert r.mem[:len(M612)] == M612
print("raton.py: bien")
