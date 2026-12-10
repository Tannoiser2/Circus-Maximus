#!/usr/bin/env python3
"""Disegna il panorama a 360 gradi (equirettangolare 4096x2048) della Roma antica intorno al Circo Massimo:
cielo, nuvole, colli, e una città di templi, portici, cupole, acquedotti, pini e cipressi su più piani di
profondità (i più lontani velati dalla foschia). Uscita: assets/img/panorama_roma.jpg"""
import math, random, sys, os
import cairocffi as cairo

W, H = 4096, 2048
HOR = H // 2
random.seed(11)
s = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H)
c = cairo.Context(s)

def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))

# cielo
g = cairo.LinearGradient(0, 0, 0, HOR)
g.add_color_stop_rgb(0.0, 0.30, 0.47, 0.72)
g.add_color_stop_rgb(0.55, 0.52, 0.68, 0.86)
g.add_color_stop_rgb(0.92, 0.86, 0.86, 0.82)
g.add_color_stop_rgb(1.0, 0.93, 0.88, 0.78)
c.set_source(g); c.rectangle(0, 0, W, HOR + 2); c.fill()
# terra sotto l'orizzonte
g = cairo.LinearGradient(0, HOR, 0, H)
g.add_color_stop_rgb(0.0, 0.60, 0.55, 0.42)
g.add_color_stop_rgb(0.3, 0.50, 0.44, 0.32)
g.add_color_stop_rgb(1.0, 0.42, 0.36, 0.26)
c.set_source(g); c.rectangle(0, HOR, W, H - HOR); c.fill()

# nuvole morbide
for i in range(70):
    x = random.uniform(0, W); y = random.uniform(HOR * 0.25, HOR * 0.82)
    for k in range(random.randint(4, 9)):
        rx = random.uniform(40, 140) * (1 + (y / HOR)); ry = rx * random.uniform(0.25, 0.4)
        xx = x + random.uniform(-160, 160); yy = y + random.uniform(-20, 20)
        rg = cairo.RadialGradient(xx, yy, 0, xx, yy, rx)
        a = random.uniform(0.10, 0.22)
        rg.add_color_stop_rgba(0, 1, 0.99, 0.97, a); rg.add_color_stop_rgba(1, 1, 1, 1, 0)
        for dx in (-W, 0, W):
            c.save(); c.translate(dx, 0); c.scale(1, ry / rx); c.translate(0, yy * (rx / ry) - yy)
            c.set_source(rg); c.arc(xx, yy, rx, 0, 2 * math.pi); c.fill(); c.restore()

def profilo(base, amp, freq, fase):
    pts = []
    for x in range(0, W + 9, 8):
        t = x / W * 2 * math.pi
        y = base - amp * (0.55 + 0.25 * math.sin(t * freq + fase) + 0.15 * math.sin(t * freq * 2.7 + fase * 1.7) + 0.05 * math.sin(t * 13 + fase))
        pts.append((x, y))
    return pts

def colle(pts, col):
    c.move_to(0, HOR + 4)
    for p in pts: c.line_to(*p)
    c.line_to(W, HOR + 4); c.close_path(); c.set_source_rgb(*col); c.fill()

# colli lontani (Albani, Gianicolo) velati
colle(profilo(HOR - 20, 170, 2, 0.4), (0.64, 0.70, 0.76))
colle(profilo(HOR - 8, 95, 3, 2.1), (0.56, 0.62, 0.52))

NEBBIA = (0.86, 0.86, 0.82)

def tempio(x, base, h, larg, col, tetto, nebbia):
    k = nebbia
    cc = mix(col, NEBBIA, k); tt = mix(tetto, NEBBIA, k); om = mix((0.35, 0.30, 0.25), NEBBIA, k)
    pod = h * 0.18
    c.set_source_rgb(*mix(cc, (0.5, 0.45, 0.4), 0.2)); c.rectangle(x - larg / 2, base - pod, larg, pod); c.fill()
    n = max(4, int(larg / (h * 0.16)))
    colh = h * 0.6
    c.set_source_rgb(*om); c.rectangle(x - larg / 2 + 2, base - pod - colh, larg - 4, colh); c.fill()
    w = larg / (n * 2 - 1)
    c.set_source_rgb(*cc)
    for i in range(n):
        c.rectangle(x - larg / 2 + i * 2 * w, base - pod - colh, w, colh); c.fill()
    c.rectangle(x - larg / 2 - 2, base - pod - colh - h * 0.07, larg + 4, h * 0.07); c.fill()
    c.set_source_rgb(*tt)
    c.move_to(x - larg / 2 - 4, base - pod - colh - h * 0.07); c.line_to(x, base - h); c.line_to(x + larg / 2 + 4, base - pod - colh - h * 0.07); c.close_path(); c.fill()

def palazzo(x, base, h, larg, col, tetto, nebbia, piani=3):
    cc = mix(col, NEBBIA, nebbia); tt = mix(tetto, NEBBIA, nebbia); fin = mix((0.28, 0.22, 0.18), NEBBIA, nebbia)
    c.set_source_rgb(*cc); c.rectangle(x - larg / 2, base - h, larg, h); c.fill()
    ph = h / piani
    for p in range(piani):
        y0 = base - h + p * ph + ph * 0.3
        n = max(2, int(larg / (ph * 0.9)))
        for i in range(n):
            ax = x - larg / 2 + (i + 0.5) * larg / n
            r = min(larg / n, ph) * 0.28
            c.set_source_rgb(*fin)
            c.rectangle(ax - r, y0 + r * 0.6, 2 * r, ph * 0.55 - r * 0.6); c.fill()
            c.arc(ax, y0 + r * 0.6, r, math.pi, 2 * math.pi); c.fill()
    c.set_source_rgb(*tt); c.rectangle(x - larg / 2 - 3, base - h - h * 0.05, larg + 6, h * 0.06); c.fill()

def cupola(x, base, r, col, nebbia):
    cc = mix(col, NEBBIA, nebbia)
    c.set_source_rgb(*mix((0.75, 0.68, 0.55), NEBBIA, nebbia)); c.rectangle(x - r, base - r * 0.7, 2 * r, r * 0.7); c.fill()
    c.set_source_rgb(*cc); c.arc(x, base - r * 0.7, r, math.pi, 2 * math.pi); c.fill()

def acquedotto(x0, x1, base, h, nebbia):
    cc = mix((0.72, 0.58, 0.42), NEBBIA, nebbia)
    c.set_source_rgb(*cc); c.rectangle(x0, base - h, x1 - x0, h); c.fill()
    w = h * 0.55
    c.set_source_rgb(*mix((0.86, 0.86, 0.82), NEBBIA, 0))  # cielo tra gli archi
    x = x0 + w * 0.25
    while x + w * 0.8 < x1:
        c.set_source_rgb(*mix((0.84, 0.85, 0.82), NEBBIA, 0.3))
        c.rectangle(x, base - h * 0.62, w * 0.7, h * 0.62); c.fill()
        c.arc(x + w * 0.35, base - h * 0.62, w * 0.35, math.pi, 2 * math.pi); c.fill()
        x += w

def pino(x, base, h, nebbia):
    tr = mix((0.35, 0.25, 0.18), NEBBIA, nebbia); fo = mix((0.20, 0.33, 0.18), NEBBIA, nebbia)
    c.set_source_rgb(*tr); c.rectangle(x - 2, base - h * 0.8, 4, h * 0.8); c.fill()
    c.set_source_rgb(*fo)
    c.save(); c.translate(x, base - h * 0.85); c.scale(1, 0.38); c.arc(0, 0, h * 0.45, 0, 2 * math.pi); c.restore(); c.fill()

def cipresso(x, base, h, nebbia):
    fo = mix((0.16, 0.28, 0.16), NEBBIA, nebbia)
    c.set_source_rgb(*fo)
    c.save(); c.translate(x, base - h * 0.5); c.scale(0.18, 1); c.arc(0, 0, h * 0.5, 0, 2 * math.pi); c.restore(); c.fill()

MARMI = [(0.93, 0.90, 0.84), (0.88, 0.84, 0.76), (0.96, 0.94, 0.90)]
INTONACI = [(0.86, 0.72, 0.52), (0.80, 0.62, 0.45), (0.90, 0.80, 0.62), (0.78, 0.55, 0.40)]
TEGOLE = [(0.66, 0.34, 0.24), (0.58, 0.30, 0.22), (0.70, 0.40, 0.28)]

# tre piani di città: lontano (nebbia), medio, vicino
for piano, (base, scala, neb, dens) in enumerate([(HOR - 30, 0.55, 0.55, 60), (HOR - 12, 0.8, 0.3, 70), (HOR + 2, 1.15, 0.08, 55)]):
    x = random.uniform(0, 40)
    while x < W:
        tipo = random.random()
        h = random.uniform(30, 70) * scala
        larg = random.uniform(40, 110) * scala
        if tipo < 0.22:
            tempio(x, base, h * 1.3, larg, random.choice(MARMI), random.choice(TEGOLE), neb)
        elif tipo < 0.6:
            palazzo(x, base, h, larg * 1.3, random.choice(INTONACI), random.choice(TEGOLE), neb, random.randint(2, 4))
        elif tipo < 0.68:
            cupola(x, base, h * 0.55, (0.78, 0.74, 0.66), neb)
        elif tipo < 0.73 and piano < 2:
            acquedotto(x, x + larg * 4, base - h * 0.2, h * 0.9, neb); x += larg * 3
        elif tipo < 0.88:
            pino(x, base, h * 1.1, neb)
        else:
            cipresso(x, base, h * 1.2, neb)
        x += larg * random.uniform(0.6, 1.1) * dens / 60

# il Palatino (a nord dell'arena, verso -Z) con i palazzi imperiali più grandi, intorno a 180 gradi
for i in range(9):
    x = W * 0.42 + i * 70
    palazzo(x, HOR + 4, random.uniform(80, 120), 120, random.choice(INTONACI), random.choice(TEGOLE), 0.05, 4)
tempio(W * 0.36, HOR + 4, 140, 150, MARMI[2], TEGOLE[0], 0.02)
tempio(W * 0.62, HOR + 4, 120, 130, MARMI[0], TEGOLE[1], 0.02)

# velo di foschia sull'orizzonte
g = cairo.LinearGradient(0, HOR - 120, 0, HOR + 30)
g.add_color_stop_rgba(0, 0.9, 0.88, 0.82, 0)
g.add_color_stop_rgba(0.75, 0.9, 0.88, 0.82, 0.25)
g.add_color_stop_rgba(1, 0.75, 0.70, 0.6, 0.0)
c.set_source(g); c.rectangle(0, HOR - 120, W, 150); c.fill()

out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), '..', 'assets', 'img', 'panorama_roma.jpg')
from PIL import Image
im = Image.frombuffer('RGBA', (W, H), bytes(s.get_data()), 'raw', 'BGRA', 0, 1).convert('RGB')
im.save(out, quality=86)
print('ok', out)
