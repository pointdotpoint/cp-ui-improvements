#!/usr/bin/python3 -S
"""TEST ONLY, inside sandbox/rehearse.sh: stands for xdotool and gamescopectl."""
import json, socket, sys
a = sys.argv[1:]
if a[0] in ("mouseup", "keyup"): sys.exit()
if a[0] == "type": a = ["type", a[-1]]
s = socket.socket(socket.AF_UNIX); s.connect("/tmp/w/s"); s.sendall((json.dumps(a) + "\n").encode()); r = s.makefile().readline().strip()
sys.exit(0 if r == "ok" else r)
