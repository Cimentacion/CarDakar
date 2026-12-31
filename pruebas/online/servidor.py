"""Imita al servidor público de PeerJS (visto el 31-12-2026): solo admite lo que manda su librería y, si no, corta con 1008.
Uso: python3 servidor.py   → ws://127.0.0.1:9877/peerjs  (PYC_SENAL)"""
import asyncio, json, time, websockets
from urllib.parse import urlparse, parse_qs
clientes, espera = {}, {}          # id → (ws, ficha) · id → [(cuándo, de, mensaje)]
CAMPOS = {"OFFER": {"sdp", "type", "connectionId", "label", "reliable", "serialization", "metadata"},
          "ANSWER": {"sdp", "type", "connectionId"}, "CANDIDATE": {"candidate", "type", "connectionId"}}


def vale(d):
    t, pl = d.get("type"), d.get("payload")
    if t not in CAMPOS or set(d) - {"type", "dst", "payload"} or not isinstance(pl, dict) or set(pl) - CAMPOS[t]: return False
    if t == "CANDIDATE":
        c = pl.get("candidate")
        return isinstance(c, dict) and set(c) <= {"candidate", "sdpMid", "sdpMLineIndex"} and (c["candidate"] == "" or c["candidate"].startswith("candidate:"))
    s = pl.get("sdp")
    return isinstance(s, dict) and s.get("type") == t.lower() and s.get("sdp", "").startswith("v=0")


async def manejar(ws):
    q = parse_qs(urlparse(ws.request.path).query)
    cid, ficha = q["id"][0], q["token"][0]
    if cid in clientes:
        if clientes[cid][1] != ficha:
            await ws.send('{"type":"ID-TAKEN"}'); await ws.close(1008); return
        await clientes[cid][0].close(1008)
    clientes[cid] = (ws, ficha)
    print("conecta", cid, flush=True)
    await ws.send('{"type":"OPEN"}')
    for _, d in espera.pop(cid, []): await ws.send(json.dumps(d))
    try:
        async for m in ws:
            d = json.loads(m)
            if d.get("type") == "HEARTBEAT": continue
            if not vale(d):
                print("CORTA a", cid, m[:300], flush=True); await ws.close(1008, "policy violation"); break
            dst = d["dst"]; d["src"] = cid
            if dst in clientes: await clientes[dst][0].send(json.dumps(d))
            else: espera.setdefault(dst, []).append((time.time(), d))
    except websockets.ConnectionClosed: pass
    finally:
        if cid in clientes and clientes[cid][0] is ws: del clientes[cid]
        print("sale", cid, flush=True)


async def caduca():
    while True:
        await asyncio.sleep(1)
        for dst in list(espera):
            if time.time() - espera[dst][0][0] > 5:
                for de in {d["src"] for _, d in espera.pop(dst)}:
                    if de in clientes: await clientes[de][0].send(json.dumps({"type": "EXPIRE", "src": dst, "dst": de}))


async def main():
    async with websockets.serve(manejar, "127.0.0.1", 9877): await caduca()
asyncio.run(main())
