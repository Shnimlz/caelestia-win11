#!/usr/bin/env python3
"""Aplicaciones recomendadas: se bajan de la publicación oficial de cada proyecto en GitHub, se comprueba su
SHA-256 y se instalan en tu carpeta personal, sin contraseña.

  apps.py lista [rapida]       qué hay instalado y qué versión es la última (JSON)
  apps.py instalar <app>…      también actualiza; escribe el avance, una línea JSON cada vez
  apps.py quitar <app>         a la papelera; tus datos y ajustes de la aplicación se quedan
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import time
import urllib.request
import zipfile
from pathlib import Path

CASA = Path.home()
DATOS = Path(os.environ.get("XDG_DATA_HOME") or CASA / ".local/share")
OPT, BIN = CASA / ".local/opt", CASA / ".local/bin"
ESTADO = DATOS / "caelestia/apps.json"
ARQ = os.uname().machine

APPS = {
    "arke": dict(repo="Koimsurai/Arke", patron=rf"arke-.+-linux-{ARQ}\.tar\.gz", tipo="tar", destino=CASA / ".local/arke.app", bin="bin/arke", id="io.github.koimsurai.Arke"),
    "helium": dict(repo="imputnet/helium-linux", patron=rf"helium-[\d.]+-{ARQ}\.AppImage", tipo="appimage", destino=OPT / "helium/Helium.AppImage", id="helium", nombre="Helium",
                   entrada="Exec={bin} %U\nCategories=Network;WebBrowser;\nMimeType=x-scheme-handler/unknown;x-scheme-handler/about;text/html;x-scheme-handler/http;x-scheme-handler/https;\nStartupWMClass=helium\n"),
    "artcraft": dict(repo="storytold/craft-launcher", patron=rf"artcraft-launcher-[\d.]+-linux-{ARQ}\.AppImage", tipo="appimage", destino=OPT / "artcraft-launcher/ArtCraftLauncher.AppImage",
                     id="ai.storyteller.artcraft-launcher", nombre="ArtCraft Launcher", entrada="Exec={bin}\nCategories=Utility;\nStartupWMClass=ai.storyteller.artcraft-launcher\n"),
    "waywallen": dict(repo="waywallen/waywallen", patron=rf"waywallen-[\d.]+-{ARQ}\.AppImage", tipo="appimage", destino=OPT / "waywallen/Waywallen.AppImage", id="org.waywallen.waywallen",
                      nombre="Waywallen", entrada="Exec={bin}\nCategories=Utility;\n",
                      extra=dict(repo="waywallen/open-wallpaper-engine", patron=rf"open-wallpaper-engine-[\d.]+-linux-{ARQ}\.zip", destino=DATOS / "waywallen/plugins/org.waywallen.open-wallpaper-engine")),
}


def di(**kw):
    print(json.dumps(kw, ensure_ascii=False), flush=True)


def lee():
    try:
        return json.loads(ESTADO.read_text())
    except (OSError, ValueError):
        return {}


def anota(app, dato):
    d = lee()
    d.pop(app, None)
    if dato:
        d[app] = dato
    ESTADO.parent.mkdir(parents=True, exist_ok=True)
    ESTADO.write_text(json.dumps(d))


def pide(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"Accept": "application/vnd.github+json", "User-Agent": "caelestia-win11"}), timeout=20)


def ultima(a):
    """La publicación estable más nueva que traiga el archivo. Si no hay ninguna (Arke en Linux), la de prueba."""
    with pide(f"https://api.github.com/repos/{a['repo']}/releases?per_page=12") as r:
        todas = [x for x in json.load(r) if not x["draft"]]
    for x in sorted(todas, key=lambda x: x["prerelease"]):
        for f in x["assets"]:
            if re.fullmatch(a["patron"], f["name"]) and re.fullmatch(r"sha256:[0-9a-f]{64}", f.get("digest") or ""):
                return {"version": x["tag_name"].lstrip("v"), "prueba": x["prerelease"], "url": f["browser_download_url"], "size": f["size"], "sha": f["digest"][7:]}
    raise RuntimeError("no hay ninguna versión para este equipo")


def suma(f):
    with open(f, "rb") as s:
        return hashlib.file_digest(s, "sha256").hexdigest()


def baja(u, destino, app, desde, hasta):
    destino.parent.mkdir(parents=True, exist_ok=True)
    tmp = tempfile.NamedTemporaryFile(dir=destino.parent, prefix=".baja-")
    h, van, aviso = hashlib.sha256(), 0, 0.0
    with pide(u["url"]) as r:
        while trozo := r.read(1 << 18):
            tmp.write(trozo)
            h.update(trozo)
            van += len(trozo)
            if time.monotonic() - aviso > 0.2:
                aviso = time.monotonic()
                di(app=app, paso="descarga", pct=desde + (hasta - desde) * van / u["size"], van=van, size=u["size"])
    if h.hexdigest() != u["sha"]:
        raise RuntimeError("lo descargado no coincide con lo publicado")
    tmp.flush()
    return tmp


def instalada(app):
    a = APPS[app]
    if not a["destino"].exists():
        return None
    if app in lee():
        return lee()[app]
    if a["tipo"] == "appimage":
        return {"version": "", "sha": suma(a["destino"])}
    r = subprocess.run([str(a["destino"] / a["bin"]), "--version"], capture_output=True, text=True, timeout=10)
    return {"version": (r.stdout.split() or [""])[-1], "sha": ""}


def papelera(p):
    if p.exists() or p.is_symlink():
        subprocess.run(["gio", "trash", str(p)], capture_output=True, check=True)


def icono(imagen, nombre):
    """El icono que trae el AppImage, a su tema."""
    with tempfile.TemporaryDirectory() as d:
        subprocess.run([str(imagen), "--appimage-extract", ".DirIcon"], cwd=d, capture_output=True, timeout=60)
        f = Path(d, "squashfs-root/.DirIcon")
        if f.is_symlink():
            subprocess.run([str(imagen), "--appimage-extract", os.readlink(f)], cwd=d, capture_output=True, timeout=60)
        if not f.is_file():
            return
        svg = f.read_bytes()[:400].lstrip().startswith((b"<?xml", b"<svg"))
        sitio = DATOS / f"icons/hicolor/{'scalable' if svg else '256x256'}/apps/{nombre}.{'svg' if svg else 'png'}"
        sitio.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(f, sitio)


def instala(app):
    a = APPS[app]
    di(app=app, paso="busca", pct=0)
    u = ultima(a)
    ya = instalada(app)
    extra = a.get("extra")
    falta_extra = extra and not extra["destino"].exists()
    destino = a["destino"]
    if not ya or ya.get("sha") != u["sha"]:
        with baja(u, destino, app, 0, 45 if falta_extra else 92) as t:
            di(app=app, paso="instala", pct=45 if falta_extra else 92)
            if a["tipo"] == "tar":
                with tempfile.TemporaryDirectory(dir=destino.parent) as d, tarfile.open(t.name) as tar:
                    tar.extractall(d, filter="data")
                    dentro = next(p for p in Path(d).iterdir() if (p / a["bin"]).is_file())
                    viejo = Path(d, ".viejo")
                    if destino.exists():
                        destino.rename(viejo)
                    dentro.rename(destino)
            else:
                nuevo = destino.with_name(destino.name + ".nuevo")
                shutil.copyfile(t.name, nuevo)
                nuevo.chmod(0o755)
                nuevo.replace(destino)
        anota(app, {"version": u["version"], "sha": u["sha"]})
    accesos(app)
    if falta_extra:
        x = ultima(extra)
        with baja(x, extra["destino"], app, 50, 95) as t, tempfile.TemporaryDirectory(dir=extra["destino"].parent) as d, zipfile.ZipFile(t.name) as z:
            z.extractall(d)
            for i in z.infolist():  # zipfile no conserva el permiso de ejecución
                if i.external_attr >> 16 & 0o111 and not i.is_dir():
                    Path(d, i.filename).chmod(0o755)
            sitio = Path(d) if Path(d, "plugin.toml").exists() else next(p.parent for p in Path(d).glob("*/plugin.toml"))
            shutil.copytree(sitio, extra["destino"])
    di(app=app, paso="hecho", pct=100, version=u["version"])


def accesos(app):
    a = APPS[app]
    BIN.mkdir(parents=True, exist_ok=True)
    apps = DATOS / "applications"
    apps.mkdir(parents=True, exist_ok=True)
    if a["tipo"] == "tar":
        b = BIN / app
        if not b.exists():
            b.unlink(missing_ok=True)
            b.symlink_to(a["destino"] / a["bin"])
        for f in (a["destino"] / "share/icons").rglob("*.*"):
            sitio = DATOS / "icons" / f.relative_to(a["destino"] / "share/icons")
            sitio.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(f, sitio)
        texto = (a["destino"] / f"share/applications/{a['id']}.desktop").read_text()
        (apps / f"{a['id']}.desktop").write_text(re.sub(r"(?m)^(Try)?Exec=\S+", lambda m: f"{m[1] or ''}Exec={a['destino'] / a['bin']}", texto))
    else:
        b = BIN / (app if app != "artcraft" else "artcraft-launcher")
        if not b.exists():  # sin FUSE 2 los AppImage se abren extrayéndose
            b.write_text(f'#!/usr/bin/env bash\n[[ -e /usr/lib/libfuse.so.2 ]] || export APPIMAGE_EXTRACT_AND_RUN=1\nexec "$HOME/{a["destino"].relative_to(CASA)}" "$@"\n')
            b.chmod(0o755)
        d = apps / f"{a['id']}.desktop"
        if not d.exists():
            icono(a["destino"], a["id"])
            d.write_text(f"[Desktop Entry]\nType=Application\nName={a['nombre']}\nIcon={a['id']}\n" + a["entrada"].format(bin=b))
    subprocess.run(["update-desktop-database", str(apps)], capture_output=True)


def quita(app):
    a = APPS[app]
    papelera(a["destino"])
    papelera(DATOS / f"applications/{a['id']}.desktop")
    papelera(BIN / ("artcraft-launcher" if app == "artcraft" else app))
    if a.get("extra"):
        papelera(a["extra"]["destino"])
    anota(app, None)


def lista(rapida):
    out = []
    for app, a in APPS.items():
        ya = instalada(app)
        d = {"id": app, "instalada": bool(ya), "version": (ya or {}).get("version", ""), "nueva": "", "size": 0, "prueba": False, "error": "",
             "repo": a["repo"], "desktop": a["id"]}
        if not rapida:
            try:
                u = ultima(a)
                d.update(nueva=u["version"], size=u["size"], prueba=u["prueba"], alDia=bool(ya) and (ya["sha"] == u["sha"] if ya.get("sha") else ya["version"] == u["version"]))
            except (OSError, RuntimeError, ValueError, KeyError) as e:
                d["error"] = str(e)
        out.append(d)
    return out


que, *resto = sys.argv[1:] or [""]
if que == "lista":
    json.dump(lista("rapida" in resto), sys.stdout, ensure_ascii=False)
elif que in ("instalar", "quitar") and resto and all(x in APPS for x in resto):
    mal = 0
    for x in resto:
        try:
            (instala if que == "instalar" else quita)(x)
        except Exception as e:  # que falle una no impide las demás
            mal = 1
            di(app=x, paso="error", pct=0, error=str(e))
    sys.exit(mal)
else:
    sys.exit(__doc__)
