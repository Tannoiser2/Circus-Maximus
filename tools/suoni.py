#!/usr/bin/env python3
"""Sintetizza gli effetti sonori del Circo (WAV mono 22050 Hz in assets/audio):
galoppo (loop), folla (loop), boato, frusta, urto, schianto, tromba (buccina), dadi, turno."""
import numpy as np, wave, os
SR = 22050
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'audio')
rng = np.random.default_rng(3)

def salva(nome, x, picco=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1.0
    x = np.clip(x / m * picco, -1, 1)
    with wave.open(os.path.join(OUT, nome + '.wav'), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype('<i2').tobytes())
    print(nome, len(x) / SR, 's')

def t(d): return np.arange(int(SR * d)) / SR
def rumore(n): return rng.standard_normal(n)
def passabasso(x, f):
    a = np.exp(-2 * np.pi * f / SR); y = np.zeros_like(x); s = 0.0
    for i in range(len(x)):
        s = (1 - a) * x[i] + a * s; y[i] = s
    return y
def passaalto(x, f): return x - passabasso(x, f)
def banda(x, f1, f2): return passabasso(passaalto(x, f1), f2)
def inviluppo(n, att, dec):
    e = np.ones(n); a = int(att * SR)
    if a > 0: e[:a] = np.linspace(0, 1, a)
    e[a:] = np.exp(-np.arange(n - a) / (dec * SR))
    return e
def riverbero(x, mix=0.25, ritardi=(0.031, 0.047, 0.071, 0.097), fb=0.45):
    y = x.copy()
    for d in ritardi:
        k = int(d * SR); z = np.zeros(len(x) + k * 6)
        z[:len(x)] = x
        for i in range(k, len(z)):
            z[i] += z[i - k] * fb
        y = y + mix * z[:len(x)] / len(ritardi)
    return y

def zoccolo(forza=1.0, tono=95):
    n = int(0.16 * SR); tt = np.arange(n) / SR
    tonfo = np.sin(2 * np.pi * tono * tt * (1 - tt * 1.5)) * np.exp(-tt / 0.03)
    sabbia = banda(rumore(n), 300, 2500) * np.exp(-tt / 0.018) * 0.7
    return (tonfo + sabbia) * forza

# --- galoppo: quattro cavalli, ritmo a tre tempi più sospensione; più strati sfasati; loop di 2 s
d = 2.0; n = int(d * SR); g = np.zeros(n)
for cav in range(4):
    passo = 1 / 2.4
    off = rng.uniform(0, passo)
    k = 0
    while True:
        base = off + k * passo
        if base >= d: break
        for j, dt in enumerate([0.0, 0.07, 0.13]):
            ts = (base + dt + rng.normal(0, 0.004)) % d
            z = zoccolo(rng.uniform(0.6, 1.0) * (1.0 if j == 2 else 0.8), rng.uniform(80, 120))
            i0 = int(ts * SR)
            fine = min(n, i0 + len(z)); g[i0:fine] += z[:fine - i0]
            if i0 + len(z) > n: g[:i0 + len(z) - n] += z[fine - i0:]
        k += 1
# rombo delle ruote sulla sabbia
ruote = passabasso(rumore(n), 180) * 2.5
g = g + ruote
salva('galoppo', g)

# --- folla: brusio di tante voci (rumore filtrato a formanti con ampiezza che respira), loop di 6 s
d = 6.0; n = int(d * SR); tt = np.arange(n) / SR
f = np.zeros(n)
for v in range(40):
    fc = rng.uniform(300, 1400)
    voce = banda(rumore(n), fc * 0.8, fc * 1.25)
    mod = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(0.3, 2.2) * tt + rng.uniform(0, 6.28))
    f += voce * mod ** 2
f += passabasso(rumore(n), 400) * 0.6
# continuità del loop: dissolvenza incrociata di 0.5 s
c = int(0.5 * SR); w = np.linspace(0, 1, c)
f[:c] = f[:c] * w + f[-c:] * (1 - w); f = f[:-c]
salva('folla', f, 0.7)

# --- boato: la folla esplode e poi cala
d = 3.2; n = int(d * SR); tt = np.arange(n) / SR
b = np.zeros(n)
for v in range(30):
    fc = rng.uniform(350, 1800)
    b += banda(rumore(n), fc * 0.7, fc * 1.3) * (0.6 + 0.4 * np.sin(2 * np.pi * rng.uniform(3, 7) * tt))
env = np.minimum(1, tt / 0.25) * np.exp(-np.maximum(0, tt - 0.8) / 1.2)
salva('boato', riverbero(b * env, 0.3))

# --- frusta: fruscio che sale e schiocco secco
d = 0.45; n = int(d * SR); tt = np.arange(n) / SR
fr = banda(rumore(n), 800, 4000) * np.where(tt < 0.12, (tt / 0.12) ** 2 * 0.25, 0)
i0 = int(0.12 * SR); m = n - i0
schiocco = passaalto(rumore(m), 2500) * np.exp(-np.arange(m) / (0.006 * SR)) * 1.6
schiocco += np.sin(2 * np.pi * 1800 * np.arange(m) / SR) * np.exp(-np.arange(m) / (0.004 * SR))
fr[i0:] += schiocco
salva('frusta', riverbero(fr, 0.2))

# --- urto: legno contro legno
d = 0.5; tt = t(d); n = len(tt)
u = (np.sin(2 * np.pi * 160 * tt) + 0.6 * np.sin(2 * np.pi * 410 * tt) + 0.3 * np.sin(2 * np.pi * 870 * tt)) * np.exp(-tt / 0.05)
u += banda(rumore(n), 200, 3000) * np.exp(-tt / 0.02) * 1.5
salva('urto', riverbero(u, 0.2))

# --- schianto: tonfo, legno che si spacca, schegge e sabbia
d = 2.0; tt = t(d); n = len(tt)
s = np.sin(2 * np.pi * 55 * tt) * np.exp(-tt / 0.18) * 2.0
s += passabasso(rumore(n), 700) * np.exp(-tt / 0.35) * 2.0
for k in range(18):
    i0 = int(rng.uniform(0.02, 0.9) * SR); m = int(0.08 * SR)
    if i0 + m > n: continue
    tk = np.arange(m) / SR
    s[i0:i0 + m] += (banda(rumore(m), 600, 5000) * np.exp(-tk / 0.012) + np.sin(2 * np.pi * rng.uniform(200, 700) * tk) * np.exp(-tk / 0.03)) * rng.uniform(0.4, 1.2)
s += banda(rumore(n), 400, 3000) * np.exp(-np.maximum(0, tt - 0.3) / 0.5) * (tt > 0.3) * 0.5
salva('schianto', riverbero(s, 0.3))

# --- tromba: squillo di buccina (quinte), vibrato e riverbero
note = [(392, 0.0, 0.28), (392, 0.32, 0.28), (523.25, 0.64, 0.3), (659.25, 0.98, 0.9)]
d = 2.6; tt = t(d); n = len(tt); tr = np.zeros(n)
for f0, t0, du in note:
    i0 = int(t0 * SR); m = int(du * SR); tk = np.arange(m) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.5 * tk) * np.minimum(1, tk / 0.2)
    fase = 2 * np.pi * f0 * np.cumsum(vib) / SR
    voce = sum(np.sin(fase * h) / h ** 1.1 for h in range(1, 9))
    env = np.minimum(1, tk / 0.03) * np.minimum(1, (du - tk) / 0.06)
    tr[i0:i0 + m] += voce * env
tr = passabasso(tr, 3500)
salva('tromba', riverbero(tr, 0.45, fb=0.55))

# --- dadi su legno: rimbalzi sempre più fitti
d = 0.9; n = int(d * SR); dd = np.zeros(n)
tk = 0.0; gap = 0.13
for k in range(9):
    i0 = int(tk * SR); m = int(0.03 * SR)
    if i0 + m > n: break
    x = np.arange(m) / SR
    dd[i0:i0 + m] += (passaalto(rumore(m), 1500) * np.exp(-x / 0.004) + np.sin(2 * np.pi * rng.uniform(1800, 3200) * x) * np.exp(-x / 0.008)) * (1 - k * 0.08)
    tk += gap; gap *= 0.78
salva('dado', riverbero(dd, 0.15))

# --- turno: un colpo di gong lontano
d = 1.6; tt = t(d)
gong = sum(np.sin(2 * np.pi * f * tt) * a for f, a in [(220, 1), (331, 0.5), (442, 0.3), (587, 0.2)]) * np.exp(-tt / 0.5) * np.minimum(1, tt / 0.01)
salva('turno', riverbero(gong, 0.3))
