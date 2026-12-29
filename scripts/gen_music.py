#!/usr/bin/env python3
"""Original music and sound for Throne and Sword (MUSIC-DIRECTION.md).

Everything here is synthesised from scratch with numpy (additive plucks, breath
flutes, frame drums, strings pads, brass, bells, noise beds).  No samples, no
Rise of Kingdoms material.  Output: client/assets/audio/*.wav (22050 Hz mono
16-bit) + a small manifest the client reads for the settings display.

  music_city.wav    90 s loop  - oud / ney / daf, calm royal court
  music_map.wav     48 s loop  - soft drums + epic strings + wind & birds
  music_battle.wav  32 s loop  - war drums, trumpet, fast strings (skill peak)
  music_menu.wav    24 s loop  - royal hall: lute, strings pad, soft bell
  victory.wav        7 s       - trumpet fanfare + fireworks + coin rain
  defeat.wav         5 s       - low drum + falling strings + short silence
  sfx_*.wav          short     - click / panel / coin / drum / trumpet / lute / bell / skill

Run:  python3 scripts/gen_music.py
"""
from __future__ import annotations

import json
import math
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "client" / "assets" / "audio"
SR = 22050

# Hijaz on D: D Eb F# G A Bb C (royal Mamluk colour, original composition).
SCALE_OFF = [0, 1, 4, 5, 7, 8, 10, 12]


def deg(d: int) -> float:
    """Scale degree (0 = D4) -> frequency in Hz (negative = lower octave)."""
    midi = 62 + 12 * (d // 8) + SCALE_OFF[d % 8]
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def _env(n: int, attack: float = 0.005, release: float = 0.05) -> np.ndarray:
    t = np.arange(n) / SR
    e = np.ones(n, dtype=np.float64)
    a = max(1, int(attack * SR))
    r = max(1, int(release * SR))
    e[:a] = np.linspace(0.0, 1.0, a)
    e[-r:] *= np.linspace(1.0, 0.0, r)
    return e


def _lp(x: np.ndarray, k: int = 24) -> np.ndarray:
    if k <= 1:
        return x
    ker = np.hanning(k)
    ker /= ker.sum()
    return np.convolve(x, ker, mode="same")


def _rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


# ---------------------------------------------------------------- instruments
def pluck(freq: float, dur: float, amp: float = 1.0, bright: float = 1.0) -> np.ndarray:
    """Oud-ish plucked string: decaying inharmonic-rich partials + short noise attack."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for k in range(1, 9):
        if freq * k > SR * 0.45:
            break
        y += (1.0 / (k ** (1.25 / bright))) * np.sin(2 * np.pi * freq * k * t + 0.4 * k)
        y *= 1.0  # keep partial weights explicit above
    # separate decays per partial group
    y2 = np.zeros(n)
    for k in range(1, 9):
        if freq * k > SR * 0.45:
            break
        y2 += (1.0 / (k ** (1.25 / bright))) * np.sin(2 * np.pi * freq * k * t) * np.exp(-t * (2.6 + 0.9 * k))
    y = y2
    click = _rng(int(freq * 7) % 99991).standard_normal(n) * np.exp(-t * 900.0) * 0.35
    y = y * (1.0 - np.exp(-t * 320.0)) + click
    return amp * y


def ney(freq: float, dur: float, amp: float = 1.0, vib: float = 5.2) -> np.ndarray:
    """Breath flute (ney): near-sine with slow vibrato, breath noise and soft attack."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = 1.0 + 0.0045 * np.sin(2 * np.pi * vib * t) * np.minimum(1.0, t * 2.5)
    ph = 2 * np.pi * freq * np.cumsum(v) / SR
    y = np.sin(ph) + 0.28 * np.sin(2 * ph) + 0.10 * np.sin(3 * ph)
    rng = _rng(int(freq * 13) % 9973)
    breath = _lp(rng.standard_normal(n), 14) * 0.25
    env = _env(n, attack=min(0.16, dur * 0.35), release=min(0.22, dur * 0.4))
    swell = 0.86 + 0.14 * np.sin(2 * np.pi * 0.31 * t + 0.7)
    return amp * (y * 0.62 + breath) * env * swell


def strings(freqs, dur: float, amp: float = 1.0, attack: float = 0.9, release: float = 1.2) -> np.ndarray:
    """Epic strings pad: detuned saw-ish partials with slow swell."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f in freqs:
        for d in (-0.004, 0.0, 0.005):
            ff = f * (1.0 + d)
            for k in range(1, 7):
                if ff * k > SR * 0.45:
                    break
                y += (1.0 / k) * np.sin(2 * np.pi * ff * k * t + 0.2 * k + d * 900.0)
    env = _env(n, attack=min(attack, dur * 0.45), release=min(release, dur * 0.45))
    swell = 0.82 + 0.18 * np.sin(2 * np.pi * 0.12 * t + 0.3)
    return amp * y * env * swell / max(1.0, len(freqs) * 2.0)


def brass(freq: float, dur: float, amp: float = 1.0, vib: float = 5.8) -> np.ndarray:
    """Trumpet-ish brass stab with bright attack."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = 1.0 + 0.006 * np.sin(2 * np.pi * vib * t) * np.minimum(1.0, t * 4.0)
    ph = 2 * np.pi * freq * np.cumsum(v) / SR
    y = np.zeros(n)
    for k in range(1, 9):
        if freq * k > SR * 0.45:
            break
        y += (1.0 / k ** 0.85) * np.sin(k * ph)
    env = _env(n, attack=min(0.06, dur * 0.25), release=min(0.16, dur * 0.4))
    bright = 0.8 + 0.2 * np.exp(-t * 5.0)
    return amp * y * env * bright * 0.42


def drum(low: float = 62.0, high: float = 150.0, dur: float = 0.5, amp: float = 1.0, noise: float = 0.5) -> np.ndarray:
    """War / frame drum: pitched pitch-drop body + noise transient."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = low + (high - low) * np.exp(-t * 26.0)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-t * (7.0 / max(0.25, dur)))
    rng = _rng(int(low * 31 + high * 7) % 99991)
    nz = _lp(rng.standard_normal(n), 8) * np.exp(-t * 55.0) * noise
    return amp * (body + nz)


def daf(dur: float = 0.28, amp: float = 1.0) -> np.ndarray:
    """Frame drum (daf): quick membrane tap + jingle."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    rng = _rng(77)
    body = np.sin(2 * np.pi * 96.0 * t) * np.exp(-t * 26.0)
    nz = _lp(rng.standard_normal(n), 6) * np.exp(-t * 60.0)
    jingle = np.sin(2 * np.pi * 5200.0 * t) * np.exp(-t * 95.0) * 0.08
    return amp * (body * 0.6 + nz * 0.5 + jingle)


def bell(freq: float, dur: float = 1.6, amp: float = 1.0) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for mult, dec in ((1.0, 2.4), (2.76, 3.6), (5.40, 5.5), (8.93, 8.0)):
        if freq * mult > SR * 0.45:
            continue
        y += (1.0 / mult) * np.sin(2 * np.pi * freq * mult * t) * np.exp(-t * dec)
    return amp * y * np.minimum(1.0, t * 500.0)


def wind(dur: float, amp: float = 1.0, seed: int = 5) -> np.ndarray:
    """Low wind bed: very low-passed noise with a slow swell."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    rng = _rng(seed)
    y = _lp(rng.standard_normal(n), 220)
    y /= max(1e-6, np.max(np.abs(y)))
    swell = 0.55 + 0.45 * np.sin(2 * np.pi * 0.07 * t + 0.4) * np.sin(2 * np.pi * 0.021 * t + 1.1)
    return amp * y * swell


def bird(seed: int = 3) -> np.ndarray:
    """Short pirched bird chirp (2-3 quick sweeps)."""
    rng = _rng(seed)
    parts = []
    for i in range(int(rng.integers(2, 4))):
        n = int(0.085 * SR)
        t = np.arange(n) / SR
        f0 = 2600.0 + rng.uniform(-260.0, 420.0)
        f = f0 * (1.0 + 0.55 * np.sin(2 * np.pi * 17.0 * t + i))
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = np.sin(ph) * np.exp(-t * 26.0) * _env(n, 0.004, 0.02)
        parts.append(y)
        parts.append(np.zeros(int(0.05 * SR)))
    return np.concatenate(parts)


def coin(dur: float = 0.16, seed: int = 1, amp: float = 1.0) -> np.ndarray:
    rng = _rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = rng.uniform(3200.0, 5200.0)
    y = np.sin(2 * np.pi * f * t) * np.exp(-t * 42.0)
    y += np.sin(2 * np.pi * f * 1.51 * t) * np.exp(-t * 60.0) * 0.6
    y += rng.standard_normal(n) * np.exp(-t * 300.0) * 0.25
    return amp * y


def firework(dur: float = 0.9, seed: int = 1, amp: float = 1.0) -> np.ndarray:
    rng = _rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    # launcher thump
    y += np.sin(2 * np.pi * 90.0 * t) * np.exp(-t * 30.0) * 0.9
    # crackle cluster
    for _ in range(26):
        i0 = int(rng.uniform(0.05, dur - 0.08) * SR)
        ln = int(0.035 * SR)
        y[i0:i0 + ln] += rng.standard_normal(ln) * np.exp(-np.arange(ln) / SR * 90.0) * 0.35
    return amp * y


# ------------------------------------------------------------------- looping
class Loop:
    def __init__(self, seconds: float, tail: float = 4.0):
        self.n = int(round(seconds * SR))
        self.tail = int(tail * SR)
        self.buf = np.zeros(self.n + self.tail)

    def add(self, t: float, sig: np.ndarray, gain: float = 1.0) -> None:
        i = int(round(t * SR))
        if i >= self.n:
            i %= self.n
        j = min(len(self.buf), i + len(sig))
        if j > i:
            self.buf[i:j] += sig[: j - i] * gain

    def render(self, peak: float = 0.86) -> np.ndarray:
        out = self.buf[: self.n].copy()
        out[: self.tail] += self.buf[self.n: self.n + self.tail]
        top = float(np.max(np.abs(out))) or 1.0
        out = out / top
        return np.tanh(out * 1.25) / np.tanh(1.25) * peak


def write_wav(name: str, x: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    x = np.clip(x, -1.0, 1.0)
    pcm = (x * 32767.0).astype("<i2")
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print(f"  {name:20s} {len(pcm) / SR:5.1f}s  {len(pcm) * 2 / 1024:7.1f} KB")


# --------------------------------------------------------------- compositions
def make_city() -> np.ndarray:
    """90 s court loop, 72 bpm: oud melody, ney answers, daf, low drone."""
    beat = 60.0 / 72.0
    loop = Loop(90.0, tail=5.0)
    # drone bed (D + A) across the whole loop, slow swell
    loop.add(0.0, strings([deg(-8), deg(-4), deg(0)], 90.0, 0.24, attack=3.0, release=3.0))
    # daf: gentle heartbeat on 1 and 3, soft tap on the off-beat
    for b in range(int(90.0 / beat)):
        t = b * beat
        if b % 4 == 0:
            loop.add(t, daf(0.32, 0.5), 0.55)
        elif b % 4 == 2:
            loop.add(t, daf(0.26, 0.34), 0.4)
        elif b % 8 == 7:
            loop.add(t, daf(0.2, 0.22), 0.24)
    # oud melody phrases (8-beat motifs, scale degrees)
    m_a = [(0, 1.5, 7), (1.5, 0.5, 6), (2, 1, 5), (3, 1, 4),
           (4, 1.5, 3), (5.5, 0.5, 4), (6, 1, 2), (7, 1, 0)]
    m_b = [(0, 1, 2), (1, 1, 3), (2, 1.5, 4), (3.5, 0.5, 5),
           (4, 1, 6), (5, 1, 5), (6, 2, 4)]
    m_c = [(0, 1, 7), (1, 0.5, 8), (1.5, 0.5, 7), (2, 1, 6), (3, 1, 5),
           (4, 2, 4), (6, 1, 3), (7, 1, 2)]
    m_d = [(0, 2, 4), (2, 1, 5), (3, 1, 6), (4, 1.5, 7), (5.5, 0.5, 6), (6, 2, 7)]
    motifs = [m_a, m_b, m_a, m_c, m_d, m_b, m_c, m_d]
    t = 0.0
    for k, motif in enumerate(motifs):
        base = k * 8.0 * beat
        for (off, dur, d) in motif:
            loop.add(base + off * beat, pluck(deg(d), min(1.7, dur * beat * 1.8), 0.55, bright=1.05))
    # ney: long sustained answers between phrases (enters at bar 8, 16, 20)
    ney_lines = [
        (9.0 * 8 * beat, 5.0 * beat, 4),
        (11.0 * 8 * beat, 5.0 * beat, 7),
        (13.0 * 8 * beat, 7.0 * beat, 3),
        (19.0 * 8 * beat, 4.0 * beat, 6),
        (21.0 * 8 * beat, 5.0 * beat, 4),
        (24.0 * 8 * beat, 8.0 * beat, 0),
    ]
    for (st, dur, d) in ney_lines:
        loop.add(st, ney(deg(d), dur * beat, 0.30))
    # a soft bell at the section starts
    for bar in (0, 8, 16, 24):
        loop.add(bar * 4 * beat, bell(deg(7) / 2.0, 2.0, 0.10))
    return loop.render()


def make_map() -> np.ndarray:
    """48 s kingdom loop, 60 bpm: soft drums, epic strings, wind and birds."""
    beat = 1.0
    loop = Loop(48.0, tail=5.0)
    loop.add(0.0, wind(48.0, 0.13, seed=11))
    # slow epic string chords: Dm-ish -> Eb -> Dm -> C (Hijaz colour)
    chords = [
        (0.0, [deg(-8), deg(-5), deg(-4), deg(0)]),
        (12.0, [deg(-9), deg(-5), deg(-3), deg(1)]),
        (24.0, [deg(-8), deg(-5), deg(-4), deg(0)]),
        (36.0, [deg(-10), deg(-6), deg(-4), deg(-2)]),
    ]
    for st, fr in chords:
        loop.add(st, strings(fr, 12.6, 0.42, attack=2.4, release=2.6))
    # soft drums every 2 beats, big hit at the section starts
    for b in range(48):
        t = b * beat
        if b % 8 == 0:
            loop.add(t, drum(52.0, 110.0, 0.8, 0.42, noise=0.25))
        elif b % 2 == 0:
            loop.add(t, drum(66.0, 130.0, 0.4, 0.18, noise=0.2))
        elif b % 4 == 3:
            loop.add(t, daf(0.2, 0.16), 0.3)
    # lonely ney line over the middle
    ney_lines = [(6.0, 7.0, 4), (14.0, 5.0, 2), (27.0, 6.0, 5), (38.0, 6.0, 0)]
    for st, dur, d in ney_lines:
        loop.add(st, ney(deg(d), dur, 0.22))
    # birds in the background (sparse, quiet)
    rng = _rng(21)
    for i in range(9):
        loop.add(float(rng.uniform(2.0, 46.0)), bird(100 + i), 0.075)
    return loop.render()


def make_battle() -> np.ndarray:
    """32 s battle loop, 120 bpm: war drums, fast strings, trumpet; skill peak."""
    beat = 0.5
    loop = Loop(32.0, tail=4.0)
    # fast string ostinato (eighths), low + high
    for i in range(int(32.0 / (beat / 2))):
        t = i * beat / 2
        d = [0, 0, 2, 0, 3, 0, 4, 2][i % 8]
        loop.add(t, pluck(deg(d - 8), 0.36, 0.20, bright=1.3))
        if i % 4 == 0:
            loop.add(t, pluck(deg(d + 0), 0.3, 0.12, bright=1.3))
    # war drums: driving pattern + rolls into the peaks
    for b in range(64):
        t = b * beat
        if b % 8 == 0:
            loop.add(t, drum(46.0, 130.0, 0.62, 0.62, noise=0.45))
        elif b % 8 == 4:
            loop.add(t, drum(54.0, 140.0, 0.5, 0.45, noise=0.35))
        elif b % 2 == 1:
            loop.add(t, drum(80.0, 160.0, 0.26, 0.26, noise=0.3))
        else:
            loop.add(t, daf(0.2, 0.3), 0.26)
    # rolls + trumpet peak at 24 s and 8 s, 16 s
    for peak in (8.0, 16.0, 24.0):
        for k in range(8):
            loop.add(peak - 0.5 + k * 0.0625, drum(70.0, 150.0, 0.2, 0.22 + 0.03 * k, noise=0.3))
        loop.add(peak, brass(deg(7), 1.15, 0.62))
        loop.add(peak, brass(deg(4), 1.15, 0.46))
        loop.add(peak, brass(deg(0), 1.15, 0.40))
        loop.add(peak, drum(44.0, 120.0, 0.9, 0.7, noise=0.5))
        loop.add(peak, strings([deg(-8), deg(-4), deg(0), deg(2)], 4.0, 0.28, attack=0.25, release=1.4))
    # low brass pedal throughout
    for st in range(0, 32, 8):
        loop.add(float(st), brass(deg(-8), 3.6, 0.26))
    return loop.render()


def make_menu() -> np.ndarray:
    """24 s royal hall loop, 60 bpm: lute arpeggio, pad, bell."""
    beat = 1.0
    loop = Loop(24.0, tail=4.0)
    loop.add(0.0, strings([deg(-8), deg(-4), deg(0)], 24.0, 0.26, attack=2.6, release=2.6))
    arp = [0, 3, 4, 7, 4, 3, 2, 4]
    for b in range(24):
        d = arp[b % 8] + (0 if (b // 8) % 2 == 0 else 1)
        loop.add(b * beat, pluck(deg(d), 1.5, 0.34, bright=1.1))
        if b % 4 == 0:
            loop.add(b * beat, pluck(deg(d - 8), 1.8, 0.22, bright=0.9))
    for bar in (0, 8, 16):
        loop.add(bar * beat, bell(deg(7) / 2.0, 2.4, 0.13))
    return loop.render()


def make_victory() -> np.ndarray:
    n = int(7.0 * SR)
    buf = np.zeros(n + int(3.0 * SR))

    def add(t: float, sig: np.ndarray, g: float = 1.0) -> None:
        i = int(t * SR)
        j = min(len(buf), i + len(sig))
        buf[i:j] += sig[: j - i] * g

    # fanfare: D - F# - A - D (Hijaz bright), held chord
    seq = [(0.0, 7, 0.55), (0.42, 8, 0.55), (0.84, 9, 0.55), (1.26, 10, 1.6)]
    for st, d, dur in seq:
        add(st, brass(deg(d), dur, 0.72))
        add(st, brass(deg(d - 6), dur, 0.4))
    add(1.26, strings([deg(-4), deg(0), deg(2), deg(4)], 4.2, 0.36, attack=0.2, release=2.4))
    # fireworks + coin rain
    for i, t in enumerate((1.5, 2.4, 3.3, 4.2)):
        add(t, firework(0.9, 50 + i, 0.5))
    rng = _rng(9)
    for i in range(22):
        add(float(rng.uniform(1.4, 5.4)), coin(0.16, 200 + i, 0.20))
    # soft bells
    add(1.26, bell(deg(7), 2.6, 0.1))
    return buf[:n] / max(1.0, float(np.max(np.abs(buf))) * 1.02) * 0.86


def make_defeat() -> np.ndarray:
    n = int(5.0 * SR)
    buf = np.zeros(n)
    addn = int(0.9 * SR)
    buf[:addn] += drum(40.0, 95.0, 0.9, 1.0, noise=0.3)[:addn]
    st = strings([deg(-10), deg(-8), deg(-4)], 3.2, 0.5, attack=0.1, release=2.2)
    i = int(0.35 * SR)
    j = min(n, i + len(st))
    buf[i:j] += st[: j - i]
    buf[int(4.1 * SR):] *= np.linspace(1.0, 0.0, n - int(4.1 * SR))
    return buf / max(1.0, float(np.max(np.abs(buf)))) * 0.82


# ------------------------------------------------------------------ sfx bank
def make_sfx() -> dict:
    out = {}
    # click: short wood + metal tick
    n = int(0.09 * SR)
    t = np.arange(n) / SR
    out["sfx_click"] = (np.sin(2 * np.pi * 880 * t) * np.exp(-t * 70.0)
                        + _rng(1).standard_normal(n) * np.exp(-t * 220.0) * 0.4) * 0.8
    # panel open: paper slide + soft bell
    n = int(0.42 * SR)
    t = np.arange(n) / SR
    paper = _lp(_rng(2).standard_normal(n), 5) * np.exp(-t * 16.0) * 0.5
    out["sfx_panel_open"] = paper + bell(deg(4) * 2.0, 0.42, 0.35)[:n]
    # panel close: paper + low thud
    n = int(0.36 * SR)
    t = np.arange(n) / SR
    out["sfx_panel_close"] = (_lp(_rng(3).standard_normal(n), 4) * np.exp(-t * 20.0) * 0.42
                              + np.sin(2 * np.pi * 150 * t) * np.exp(-t * 30.0) * 0.5)
    # coin
    out["sfx_coin"] = coin(0.16, 7, 0.9)
    # single war drum
    out["sfx_drum"] = drum(48.0, 130.0, 0.7, 0.95, noise=0.4)
    # trumpet note
    out["sfx_trumpet"] = brass(deg(7), 0.7, 0.9)
    # lute pluck
    out["sfx_lute"] = pluck(deg(4), 1.2, 0.85, bright=1.15)
    # bell
    out["sfx_bell"] = bell(deg(7) / 2.0, 1.8, 0.8)
    # commander skill peak: trumpet + drum + rising sparkle
    n = int(1.3 * SR)
    t = np.arange(n) / SR
    sk = np.zeros(n)
    for part in (brass(deg(7), 0.9, 0.8), drum(46.0, 130.0, 0.8, 0.8, noise=0.4)):
        m = min(n, len(part))
        sk[:m] += part[:m]
    sk += np.sin(2 * np.pi * (1200 + 2400 * t) * t) * np.exp(-t * 6.0) * 0.12
    out["sfx_skill"] = sk
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    print("Synthesising original music (no samples, no RoK material):")
    tracks = {
        "music_city.wav": (make_city, 90.0, True, "city"),
        "music_map.wav": (make_map, 48.0, True, "map"),
        "music_battle.wav": (make_battle, 32.0, True, "battle"),
        "music_menu.wav": (make_menu, 24.0, True, "menu"),
        "victory.wav": (make_victory, 7.0, False, "victory"),
        "defeat.wav": (make_defeat, 5.0, False, "defeat"),
    }
    meta = {"sample_rate": SR, "tracks": {}, "sfx": []}
    for name, (fn, secs, loop, scene) in tracks.items():
        x = fn()
        write_wav(name, x)
        meta["tracks"][scene] = {"file": name, "seconds": round(len(x) / SR, 2), "loop": loop}
    for name, sig in make_sfx().items():
        write_wav(name + ".wav", sig)
        meta["sfx"].append(name)
    (OUT / "music_manifest.json").write_text(json.dumps(meta, indent=1))
    total = sum(p.stat().st_size for p in OUT.glob("*.wav"))
    print(f"MUSIC_OK files={len(list(OUT.glob('*.wav')))} total_bytes={total}")


if __name__ == "__main__":
    main()
