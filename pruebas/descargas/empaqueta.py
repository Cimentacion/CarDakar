#!/usr/bin/env python3
"""Prepara las descargas por novedades: compara el juego exportado con el catálogo anterior y saca solo lo que ha cambiado.

  empaqueta.py polvo.pck VERSION FIRMA URL_DE_LOS_TROZOS salida/ [catalogo_anterior.gz ...]

Deja en salida/: subir/ (trozos nuevos pN_k.bin y catálogo mN.gz), puente.pck (lo que baja el actualizador de antes),
base_apk.bin (la lista de lo que lleva el APK, va dentro de él), novedades.json (lo que se añade a version.json) y
guardar.txt (lo que debe seguir publicado; lo demás se puede borrar)."""
import sys, os, struct, json, gzip, hashlib, pathlib
from concurrent.futures import ThreadPoolExecutor
import zstandard

TROZO = 6_000_000
CHICOS, CHICO = 24, 1_500_000


def lee(pck):
    b = open(pck, "rb").read()
    assert b[:4] == b"GDPC"
    fmt, _, _, _, fl = struct.unpack("<5I", b[4:24])
    base, d = struct.unpack("<QQ", b[24:40])
    assert fmt >= 3 and not fl & 5, "paquete cifrado o disperso"
    n, = struct.unpack("<I", b[d:d + 4])
    p = d + 4
    f = {}
    for _ in range(n):
        k, = struct.unpack("<I", b[p:p + 4])
        nom = b[p + 4:p + 4 + k].rstrip(b"\0").decode()
        p += 4 + k
        o, s = struct.unpack("<QQ", b[p:p + 16])
        dat = memoryview(b)[base + o:base + o + s]
        p += 36
        f[nom.removeprefix("res://")] = (hashlib.md5(dat).hexdigest(), dat)
    return f


def escribe(ruta, f):
    """Un .pck a mano (formato 4) con los ficheros {ruta: bytes}"""
    c = bytearray(struct.pack("<4s5IQQ", b"GDPC", 4, 4, 0, 0, 2, 112, 0) + b"\0" * 72)
    d = []
    for r, dat in f.items():
        c += b"\0" * (-len(c) % 16)
        d.append((r, len(c) - 112, len(dat), hashlib.md5(dat).digest()))
        c += dat
    c += b"\0" * (-len(c) % 16)
    c[32:40] = struct.pack("<Q", len(c))
    c += struct.pack("<I", len(d))
    for r, o, s, m in d:
        n = r.encode()
        n += b"\0" * (-len(n) % 4)
        c += struct.pack("<I", len(n)) + n + struct.pack("<QQ", o, s) + m + struct.pack("<I", 0)
    pathlib.Path(ruta).write_bytes(c)


def main():
    pck, v, firma, url, sal = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4], pathlib.Path(sys.argv[5])
    aqui = pathlib.Path(__file__).resolve().parent
    (sal / "subir").mkdir(parents=True, exist_ok=True)
    f = lee(pck)
    viejos = []
    for a in sys.argv[6:]:
        try:
            viejos.append(json.loads(gzip.open(a).read()))
        except Exception as ex:
            print("catálogo anterior ilegible", a, ex)
    viejos.sort(key=lambda c: -c["v"])
    hechos, trozos = {}, {}          # md5 → [trozo, dónde, bytes comprimidos]; trozo → [bytes, md5]
    if viejos:
        c = viejos[0]
        vivos = {q[0]: q for q in c["f"].values()}
        usa = {}
        ahora = {m for m, _ in f.values()}
        for m, q in vivos.items():
            if m in ahora:
                usa[q[2]] = usa.get(q[2], 0) + q[4]
        chicos = [t for t in usa if c["trozos"][t][0] < CHICO]
        fuera = set(chicos) if len(chicos) > CHICOS else set()          # muchos trocitos: se juntan
        fuera |= {t for t, b in usa.items() if c["trozos"][t][0] >= CHICO and b < c["trozos"][t][0] * 0.4}          # casi todo caducado
        for m, q in vivos.items():
            if m in ahora and q[2] not in fuera:
                hechos[m] = [q[2], q[3], q[4]]
                trozos[q[2]] = c["trozos"][q[2]]
    nuevos = []
    vistos = set(hechos)
    # lo menudo y los guiones, juntos al final: es lo que cambia en cada versión
    for r in sorted(f, key=lambda r: (r.endswith((".gd", ".cfg", ".bin", ".binary", ".remap", ".import", ".scn")) or len(f[r][1]) < 50_000, r)):
        m, dat = f[r]
        if m not in vistos:
            vistos.add(m)
            nuevos.append((r, m, dat))

    def comprime(x):
        z = zstandard.ZstdCompressor(level=17).compress(x[2])
        return x[1], (z if len(z) < len(x[2]) * 0.98 else bytes(x[2]))

    k, b = 0, bytearray()

    def cierra():
        nonlocal k, b
        if b:
            nom = f"p{v}_{k}.bin"
            (sal / "subir" / nom).write_bytes(b)
            trozos[nom] = [len(b), hashlib.md5(b).hexdigest()]
            k, b = k + 1, bytearray()

    with ThreadPoolExecutor(os.cpu_count()) as ex:
        for m, z in ex.map(comprime, nuevos):
            if b and len(b) + len(z) > TROZO:
                cierra()
            hechos[m] = [f"p{v}_{k}.bin", len(b), len(z)]
            b += z
    cierra()
    cat = {"v": v, "firma": firma, "trozos": trozos, "f": {r: [m, len(dat), *hechos[m]] for r, (m, dat) in f.items()}}
    z = gzip.compress(json.dumps(cat, separators=(",", ":")).encode(), 9, mtime=0)
    (sal / "subir" / f"m{v}.gz").write_bytes(z)
    (sal / "base_apk.bin").write_bytes(gzip.compress(json.dumps({"v": v, "f": {r: q[0] for r, q in f.items()}}, separators=(",", ":")).encode(), 9, mtime=0))
    (sal / "novedades.json").write_text(json.dumps({"v": v, "url": url, "bytes": len(z)}))
    escribe(sal / "puente.pck", {
        "escenas/Main.tscn.remap": b'[remap]\n\npath="res://novedades/cargador.tscn"\n',
        "novedades/cargador.tscn": b'[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://novedades/cargador.gd" id="1"]\n\n[node name="Cargador" type="Control"]\nscript = ExtResource("1")\n',
        "novedades/cargador.gd": (aqui / "cargador.gd").read_bytes(),
        "novedades/Novedades.gd": (aqui.parent.parent / "scripts" / "Novedades.gd").read_bytes()})
    # quien esté bajando con el catálogo de antes puede acabar: se guardan los dos últimos
    guarda = set(trozos) | {f"m{v}.gz"}
    for c in viejos[:2]:
        guarda |= set(c["trozos"]) | {f"m{c['v']}.gz"}
    (sal / "guardar.txt").write_text("\n".join(sorted(guarda)) + "\n")
    print(f"v{v}: {len(f)} ficheros, {len(nuevos)} nuevos en {k} trozos = {sum(p.stat().st_size for p in (sal / 'subir').glob('*.bin')) / 1e6:.2f} MB; "
          f"en total {len(trozos)} trozos, {sum(t[0] for t in trozos.values()) / 1e6:.0f} MB; catálogo {len(z) / 1e3:.0f} KB")


main()
