#!/usr/bin/env python3
"""Generate hyprisland's UI sound theme (soft, short, quiet sine/FM blips).

Every sound is synthesized here, so the set is ours and ships under the repo's MIT
license. Re-run to regenerate: python3 tools/make-sounds.py config/hyprisland/sounds
"""
import math, struct, sys, wave
from pathlib import Path

RATE = 48000

def env(t, dur, attack=0.004, release=None):
    release = release or dur * 0.85
    if t < attack:
        return t / attack
    return max(0.0, math.exp(-5.0 * (t - attack) / release))

def tone(freqs, dur, gain=0.25, fm=0.0, bend=0.0, attack=0.004):
    """freqs: list of (start_s, hz, weight) partials; bend: pitch glide in semitones over dur."""
    n = int(RATE * dur)
    out = [0.0] * n
    for start, hz, w in freqs:
        s0 = int(start * RATE)
        phase = 0.0
        for i in range(s0, n):
            t = (i - s0) / RATE
            f = hz * (2 ** (bend * t / dur / 12))
            phase += 2 * math.pi * f / RATE
            mod = math.sin(phase * 2.0) * fm
            out[i] += w * math.sin(phase + mod) * env(t, dur - start, attack)
    peak = max(1e-9, max(abs(x) for x in out))
    return [x / peak * gain for x in out]

SOUNDS = {
    # name: (partials, duration, gain, fm, bend)
    "launch":     ([(0, 880, 1.0), (0, 1760, 0.18)], 0.09, 0.16, 0.0, 2.0),
    "notify":     ([(0, 1046.5, 1.0), (0.075, 1568, 0.9)], 0.32, 0.22, 0.25, 0),
    "toggle-on":  ([(0, 660, 1.0), (0.045, 990, 0.8)], 0.12, 0.17, 0.0, 0),
    "toggle-off": ([(0, 990, 0.8), (0.045, 660, 1.0)], 0.12, 0.15, 0.0, 0),
    "screenshot": ([(0, 2200, 0.6), (0.03, 1400, 1.0)], 0.10, 0.18, 0.6, -4.0),
    "timer":      ([(0, 784, 1.0), (0.16, 988, 1.0), (0.32, 1175, 1.0)], 0.75, 0.24, 0.15, 0),
    "error":      ([(0, 392, 1.0), (0.09, 330, 1.0)], 0.26, 0.20, 0.4, 0),
    "phone":      ([(0, 1318.5, 1.0), (0.06, 1760, 0.7)], 0.22, 0.20, 0.2, 0),
    "plug":       ([(0, 523.25, 1.0), (0.07, 784, 1.0)], 0.22, 0.18, 0.0, 0),
    "unplug":     ([(0, 784, 1.0), (0.07, 523.25, 1.0)], 0.22, 0.16, 0.0, 0),
    "volume":     ([(0, 1200, 1.0)], 0.05, 0.12, 0.0, 0),
}

def write(path, samples):
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))

def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else "config/hyprisland/sounds")
    out.mkdir(parents=True, exist_ok=True)
    for name, (partials, dur, gain, fm, bend) in SOUNDS.items():
        write(out / f"{name}.wav", tone(partials, dur, gain, fm, bend))
    print(f"wrote {len(SOUNDS)} sounds to {out}")

if __name__ == "__main__":
    main()
