"""TEST ONLY, inside sandbox/rehearse.sh: stands for the wardrobe mod's virtual controller (same FIFO, no device)."""
import os, subprocess
d = os.environ["HARNESS_RUN"]; os.makedirs(d, exist_ok=True); os.mkfifo(d + "/cmd")
while True:
    with open(d + "/cmd") as f:
        for l in f: subprocess.run(["/usr/bin/xdotool-stub", "pad", l.strip()])
