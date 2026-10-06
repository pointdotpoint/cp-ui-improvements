"""Test for HudColors.reds: a Python port of CCUIHudColors.Refresh / GetColor with
CCUI_ReadHudPainter, run on random sequences of HUD Painter presets (lists of (name, type,
color)). Checks that after each refresh a palette lookup returns the active preset's Default
color for that name, the built-in color for a name the preset lacks, and the built-in colors
after a read that found nothing (Johnny colors never count, and nothing from an earlier preset
lingers). Mutations of the port must be caught. Keep in step with the .reds logic.
"""
import random

class HudColors:
    def __init__(self, mutation=None):
        self.names, self.colors, self.loaded, self.mutation = [], [], False, mutation

    def refresh(self, preset):                                   # Refresh + PMUI_ReadHudPainter
        if self.mutation != "no_clear":
            self.names, self.colors = [], []
        for name, typ, color in preset:
            if typ == "Default" or self.mutation == "johnny_too":
                self.names.append(name); self.colors.append(color)
        self.loaded = len(self.names) > 0

    def get_color(self, name, fallback):
        if not self.loaded:
            return fallback
        if name in self.names:
            return self.colors[self.names.index(name)]
        return fallback if self.mutation != "no_fallback" else None

def expected(preset, name, fallback):
    for n, t, c in preset:
        if n == name and t == "Default":
            return c
    return fallback

def run(seeds=3000, mutation=None):
    errors = {}
    pool = [f"MainColors.C{i}" for i in range(10)]
    for seed in range(seeds):
        rnd = random.Random(seed)
        hud = HudColors(mutation)
        for step in range(rnd.randint(1, 4)):
            preset = []
            for name in rnd.sample(pool, rnd.randint(0, len(pool))):
                typ = "Default" if rnd.random() < 0.7 else "Johnny"
                preset.append((name, typ, (step, rnd.random())))
            hud.refresh(preset)
            for name in pool:
                got, want = hud.get_color(name, "fallback"), expected(preset, name, "fallback")
                if got != want:
                    errors.setdefault("wrong color", (seed, step, name, got, want))
                    return errors
    return errors

MUTATIONS = ["no_clear", "johnny_too", "no_fallback"]

if __name__ == "__main__":
    errors = run()
    for k, v in errors.items(): print("FAIL:", k, v)
    missed = [m for m in MUTATIONS if not run(1000, m)]
    for m in missed: print("FAIL: mutation not caught:", m)
    print("RESULT:", "PASS" if not errors and not missed else "FAIL")
