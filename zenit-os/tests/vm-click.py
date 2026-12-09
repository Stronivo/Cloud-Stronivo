#!/usr/bin/env python3
"""Kliknięcie w maszynie testowej QEMU przez QMP (tablet USB, współrzędne absolutne).
Użycie: vm-click.py <qmp.sock> X Y [liczba_kliknięć] [szer] [wys]"""
import json, socket, sys, time
sock, x, y = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
n = int(sys.argv[4]) if len(sys.argv) > 4 else 1
w = int(sys.argv[5]) if len(sys.argv) > 5 else 1280
h = int(sys.argv[6]) if len(sys.argv) > 6 else 800
s = socket.socket(socket.AF_UNIX); s.connect(sock); f = s.makefile('rw')
f.readline()
def cmd(c, a=None):
    f.write(json.dumps({"execute": c, **({"arguments": a} if a else {})}) + "\n"); f.flush()
    while True:
        r = json.loads(f.readline())
        if "return" in r or "error" in r: return r
cmd("qmp_capabilities")
ax = lambda v, m: {"type": "abs", "data": {"axis": "x" if m == w else "y", "value": v * 32767 // (m - 1)}}
cmd("input-send-event", {"events": [ax(x, w), ax(y, h)]})
time.sleep(0.2)
for _ in range(n):
    for down in (True, False):
        cmd("input-send-event", {"events": [{"type": "btn", "data": {"button": "left", "down": down}}]})
        time.sleep(0.08)
    time.sleep(0.1)
