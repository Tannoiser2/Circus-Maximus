#!/usr/bin/env python3
"""Ricompone il tabellone di Circus Maximus con le tabelle in italiano (stessa grafica: fondo crema, righe alterne
color sabbia, bordo nero, carattere con le grazie).
Uso: python3 tools/tabellone_it.py tabellone_originale.png assets/img/tabellone.jpg
"""
import sys
from PIL import Image, ImageDraw, ImageFont

SRC, DST = sys.argv[1], sys.argv[2]
FONT = 'assets/font/EBGaramond[wght].ttf'

def font(size, peso=500, corsivo=False):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([peso])
    except Exception:
        pass
    return f

im = Image.open(SRC).convert('RGB')
d = ImageDraw.Draw(im)
CREMA = im.getpixel((300, 1500))
STRISCIA = (234, 214, 160)
NERO = (20, 16, 12)

def larghezza(t, f):
    return d.textlength(t, font=f)

def a_capo(t, f, w):
    parole = t.split(' ')
    righe, cur = [], ''
    for p in parole:
        prova = (cur + ' ' + p).strip()
        if larghezza(prova, f) <= w:
            cur = prova
        else:
            righe.append(cur); cur = p
    if cur:
        righe.append(cur)
    return righe

def riquadro(x, y, w, h):
    d.rectangle([x - 6, y - 6, x + w + 6, y + h + 6], fill=CREMA)
    d.rectangle([x, y, x + w, y + h], fill=CREMA, outline=NERO, width=9)

def tabella(box, titolo, intest, righe, colw, note=None, dim=None, allinea=None, titolo2=None, testo_lungo=False):
    """box (x,y,w,h); intest: lista di righe d'intestazione (liste di celle); righe: liste di celle;
    colw: larghezze relative delle colonne."""
    x, y, w, h = box
    riquadro(x, y, w, h)
    pad = 26
    iw = w - 2 * pad
    # dimensione del carattere: la più grande che ci sta
    for size in range(dim or 40, 12, -1):
        ft = font(int(size * 1.15), 700)
        fh = font(size, 650)
        fc = font(size, 500)
        fn = font(int(size * 0.8), 500)
        cols = [iw * c / sum(colw) for c in colw]
        alt_r = int(size * 1.22)
        tot = int(size * 1.6)
        if titolo2:
            tot += int(size * 1.4)
        tot += len(intest) * alt_r + 10
        celle_righe = []
        for r in righe:
            if testo_lungo:
                lines = a_capo(r[1], fc, cols[1] - 12)
                celle_righe.append(lines)
                tot += max(1, len(lines)) * int(size * 1.08) + 8
            else:
                tot += alt_r
        note_l = []
        if note:
            for n in note:
                note_l += a_capo(n, fn, iw)
            tot += len(note_l) * int(size * 0.95) + 8
        if tot <= h - 2 * pad + 10:
            break
    cy = y + pad - 4
    tw = larghezza(titolo, ft)
    d.text((x + (w - tw) / 2, cy), titolo, font=ft, fill=NERO)
    cy += int(size * 1.6)
    if titolo2:
        d.text((x + pad, cy), titolo2, font=fh, fill=NERO)
        cy += int(size * 1.4)
    def riga(celle, f, yy, sfondo=None, alt=None):
        alt = alt or alt_r
        if sfondo:
            d.rectangle([x + 10, yy - 2, x + w - 10, yy + alt - 3], fill=sfondo)
        cx = x + pad
        for i, c in enumerate(celle):
            al = (allinea[i] if allinea else ('l' if i == 0 else 'c'))
            if al == 'c':
                d.text((cx + (cols[i] - larghezza(c, f)) / 2, yy), c, font=f, fill=NERO)
            elif al == 'r':
                d.text((cx + cols[i] - larghezza(c, f) - 6, yy), c, font=f, fill=NERO)
            else:
                d.text((cx + 4, yy), c, font=f, fill=NERO)
            cx += cols[i]
    for r in intest:
        riga(r, fh, cy)
        cy += alt_r
    d.line([x + pad, cy, x + w - pad, cy], fill=NERO, width=3)
    cy += 8
    for i, r in enumerate(righe):
        if testo_lungo:
            lines = celle_righe[i]
            alt = max(1, len(lines)) * int(size * 1.08) + 8
            if i % 2 == 0:
                d.rectangle([x + 10, cy - 3, x + w - 10, cy + alt - 5], fill=STRISCIA)
            d.text((x + pad + 4, cy), r[0], font=fc, fill=NERO)
            for k, l in enumerate(lines):
                d.text((x + pad + cols[0] + 4, cy + k * int(size * 1.08)), l, font=fc, fill=NERO)
            cy += alt
        else:
            riga(r, fc, cy, STRISCIA if i % 2 == 0 else None)
            cy += alt_r
    if note:
        cy += 6
        for l in note_l:
            d.text((x + pad, cy), l, font=fn, fill=NERO)
            cy += int(size * 0.95)

# 9.5 ferite ai cavalli
tabella((85, 132, 506, 428), '9.5 FERITE AI CAVALLI', [['Tiro*', 'Ferite al cavallo']],
        [['da 0 a 5', 'nessuna'], ['da 6 a 8', '1 punto'], ['9 o 10', '2 punti'], ['11', '3 punti'], ['12', '4 punti'],
         ['13', '5 punti'], ['14', '6 punti'], ['15 o più', '8 punti']], [1, 1.4],
        note=['* +3 con le falci (carro pesante), -3 con il carro leggero'], dim=44)
# 12.2 relitto
tabella((78, 666, 524, 431), '12.2 DOVE CADE IL RELITTO', [['Tiro', 'Posizione del relitto']],
        [['2', '1 corsia a sinistra, 3 caselle avanti'], ['3', '2 corsie a destra, 5 caselle avanti'],
         ['4', 'resta nella casella del ribaltamento'], ['5', 'stessa corsia, 2 caselle avanti'],
         ['6', 'stessa corsia, 1 casella avanti'], ['7', '1 corsia a destra, 3 caselle avanti'],
         ['8', '1 corsia a sinistra, 1 casella avanti'], ['9', '1 corsia a destra, 4 caselle avanti'],
         ['10', '3 corsie a destra, 2 caselle avanti'], ['11', '4 corsie a destra, 6 caselle avanti'],
         ['12', '3 corsie a sinistra, 4 caselle avanti']], [0.45, 3.2], allinea=['c', 'l'], dim=36)
# preparazione del carro
x, y, w, h = 65, 2070, 784, 770
riquadro(x, y, w, h)
ft = font(34, 700); fh = font(30, 650); fc = font(30, 500)
t = 'TABELLE DI PREPARAZIONE DEL CARRO'
d.text((x + (w - larghezza(t, ft)) / 2, y + 22), t, font=ft, fill=NERO)
def mini(y0, tit, intest, righe, colw):
    d.text((x + (w - larghezza(tit, fh)) / 2, y0), tit, font=fh, fill=NERO)
    y0 += 40
    cols = [(w - 60) * c / sum(colw) for c in colw]
    for r_i, r in enumerate([intest] + righe):
        if r_i > 0 and r_i % 2 == 1:
            d.rectangle([x + 14, y0 - 2, x + w - 14, y0 + 33], fill=STRISCIA)
        cx = x + 30
        f = fh if r_i == 0 else fc
        for i, c in enumerate(r):
            if i == 0:
                d.text((cx, y0), c, font=f, fill=NERO)
            else:
                d.text((cx + (cols[i] - larghezza(c, f)) / 2, y0), c, font=f, fill=NERO)
            cx += cols[i]
        y0 += 36
        if r_i == 0:
            d.line([x + 30, y0 - 2, x + w - 30, y0 - 2], fill=NERO, width=2)
    return y0
yy = mini(y + 90, '3.61 FERITE DELL\'AURIGA', ['Tiro', '1', '2', '3', '4', '5', '6', '7', '8'],
          [['Ferite', '5', '6', '6', '7', '7', '8', '9', '10']], [1.6, 1, 1, 1, 1, 1, 1, 1, 1])
yy = mini(yy + 24, '3.63 VELOCITÀ DELLA SQUADRA', ['Categoria/Dado', '1', '2', '3', '4', '5', '6'],
          [['2', '7447', '7536', '7545', '7436', '6446', '7435'], ['1', '6445', '6435', '5445', '6335', '5435', '5335'],
           ['0', '5434', '4444', '5325', '5424', '5324', '4334']], [2.2, 1, 1, 1, 1, 1, 1])
yy = mini(yy + 24, '3.64 RESISTENZA DELLA SQUADRA', ['Categoria/Dado', '1', '2', '3', '4', '5', '6'],
          [['2', '74', '71', '68', '65', '62', '59'], ['1', '55', '52', '49', '46', '43', '40'],
           ['0', '36', '33', '30', '27', '24', '21']], [2.2, 1, 1, 1, 1, 1, 1])
# 9.54 + 9.55
x, y, w, h = 978, 2067, 694, 777
riquadro(x, y, w, h)
def blocco(y0, tit, intest, righe, colw, size=29):
    ft2 = font(int(size * 1.2), 700); fh2 = font(size, 650); fc2 = font(size, 500)
    d.text((x + (w - larghezza(tit, ft2)) / 2, y0), tit, font=ft2, fill=NERO)
    y0 += int(size * 1.6)
    cols = [(w - 60) * c / sum(colw) for c in colw]
    for r_i, r in enumerate([intest] + righe):
        if r_i > 0 and r_i % 2 == 1:
            d.rectangle([x + 14, y0 - 2, x + w - 14, y0 + int(size * 1.15)], fill=STRISCIA)
        cx = x + 30
        f = fh2 if r_i == 0 else fc2
        for i, c in enumerate(r):
            d.text((cx + 4, y0), c, font=f, fill=NERO)
            cx += cols[i]
        y0 += int(size * 1.2)
        if r_i == 0:
            d.line([x + 30, y0 - 2, x + w - 30, y0 - 2], fill=NERO, width=2)
    return y0
yy = blocco(y + 22, '9.54 DANNI AI CARRI', ['3 dadi e modificatori', 'Risultato'],
            [['6 o meno', 'danni al carro di chi attacca'], ['7, 8 o 9', 'danni a entrambi i carri'],
             ['10, 11 o 12', 'nessun effetto'], ['13 o più', 'danni al carro del difensore']], [1.25, 1.75], 27)
yy = blocco(yy + 26, '9.55 DANNI ALLA RUOTA', ['Tiro*', 'Danni alla ruota'],
            [['da 0 a 4', '1 punto'], ['da 5 a 7', '2 punti'], ['8 o 9', '3 punti'], ['10 o 11', '4 punti'],
             ['12', '5 punti'], ['13', '6 punti'], ['14', '7 punti'], ['15', '8 punti']], [1, 1.4], 27)
d.text((x + 30, yy + 4), '* +3 se l\'avversario ha le falci, -3 se ha il carro leggero', font=font(22, 500), fill=NERO)
# 13.1 colpi critici
tabella((1798, 2094, 784, 731), '13.1 COLPI CRITICI', [['Tiro', 'Risultato']], [
    ['2', 'Il difensore, impigliato nella frusta, viene tirato giù dal carro (Aurighi trascinati, 16). Chi attacca perde la frusta.'],
    ['3', 'Ferita grave: il modificatore dell\'auriga scende di uno.'],
    ['4', 'Ferita al braccio: per tutta la corsa il dado della frusta ai cavalli e la resistenza che costa si dimezzano (per eccesso).'],
    ['5', 'Ferita all\'occhio: il difensore non può più scartare gli attacchi da quel lato; può frenare, e scartare dall\'altro lato.'],
    ['6', 'Preso di sorpresa: si ripete la frustata con un punto in meno di fattore, senza spendere passi.'],
    ['7', 'Ferita profonda: un\'altra ferita all\'auriga.'],
    ['8-11', 'Nessun effetto.'],
    ['12', 'Fruste impigliate: i due tirano 2 dadi più le ferite che restano loro; chi fa di più tira giù l\'altro dal carro (16). Chi attacca perde la frusta.'],
], [0.55, 5], testo_lungo=True, dim=31, allinea=['c', 'l'])
# 9.42 frustate
LEG = {'M': 'V', 'B': 'F', 'G': 'P', 'W': 'C', 'S': 'S', '-': '—'}
FR = ["MMBGWMS-MG", "GMGBBWBSGS", "B-WMBBWGMB", "GBMWMMGBSS", "-GBBWGMMBW", "G-GGGSSSSS", "-G--SWWWWW",
      "MMMS---BWB", "MWS--BBW-M", "WS-MB-B-B-", "SM-WMB-MBB"]
tabella((2722, 2190, 997, 584), '9.42 FRUSTATE CONTRO L\'AURIGA',
        [['', 'Fattore di frustata'], ['Tiro', '-4', '-3', '-2', '-1', '0', '+1', '+2', '+3', '+4', '+5']],
        [[str(r + 2)] + [LEG[c] for c in FR[r]] for r in range(11)], [1.4] + [1] * 10,
        note=['F frena  ·  S scarta di lato  ·  V perde velocità  ·  C colpito (ferita)  ·  P frusta presa  ·  — nessun effetto'], dim=40)
# 14.3 relitti
tabella((3897, 2165, 784, 631), '14.3 INVESTIRE UN RELITTO', [['3 dadi - mod.', 'Risultato']], [
    ['8 o meno', 'Nessun effetto: si passa indenni.'],
    ['9-10', 'Auriga scosso (come «Sc»).'],
    ['11', 'Carro danneggiato: un dado per ruota meno 3; il risultato è il danno (0 o meno: nessuno).'],
    ['12-13', 'Cavalli azzoppati: un dado per cavallo meno 3; il risultato sono le ferite.'],
    ['14', 'Cavalli azzoppati gravemente: come sopra, senza togliere 3.'],
    ['15-16', 'Pericolo di ribaltamento: come lo sforzo in curva (velocità sicura sul relitto: 1).'],
    ['17 o più', 'La biga si ribalta.'],
], [1.35, 3.6], testo_lungo=True, dim=32, allinea=['l', 'l'])
# 7.32 sforzo in curva
SEQ = ['S', 'SS', 'Sc', 'CS', 'CD']
def sf(t, p):
    if t <= 4:
        return '—'
    k = min(t, 18) - (14 - p)
    if k < 0:
        return '—'
    return SEQ[k] if k < 5 else 'R'
tabella((4830, 2052, 969, 804), '7.32 SFORZO IN CURVA',
        [['3 dadi', 'Punti di sforzo'], ['meno mod.', '1', '2', '3', '4', '5', '6', '7', '8', '9+']],
        [[('4 o meno' if t == 4 else ('18 o più' if t == 18 else str(t)))] + [sf(t, p) for p in range(1, 10)] for t in range(4, 19)],
        [2.0] + [1] * 9,
        note=['S sbanda di una corsia  ·  SS di due  ·  Sc auriga scosso (-3)  ·  CS / CD cavallo esterno sinistro / destro ferito  ·  R ribaltamento'], dim=36)
# sottotitolo sulla spina
sp = im.getpixel((3870, 1130))
d.rectangle([3880, 930, 4470, 1120], fill=sp)
fs = ImageFont.truetype('assets/font/Marcellus-Regular.ttf', 74)
for i, t in enumerate(['Corse di bighe', 'nel Circo Massimo']):
    d.text((4175 - larghezza(t, fs) / 2, 940 + i * 88), t, font=fs, fill=(40, 34, 26))
# «Lane» della griglia di partenza: «Corsia»
righe = [1234, 1319, 1413, 1506, 1599, 1692, 1785, 1878, 1971]
fl = ImageFont.truetype('assets/font/Marcellus-Regular.ttf', 20)
fn = ImageFont.truetype('assets/font/Marcellus-Regular.ttf', 40)
for L in range(1, 9):
    g = 17 - L
    x0 = int(1626 - 93 * g); y0, y1 = righe[L - 1], righe[L]
    fondo = CREMA
    d.rectangle([x0 + 8, y0 + 8, x0 + 85, y1 - 8], fill=fondo)
    t = Image.new('RGBA', (80, 30), (0, 0, 0, 0)); td = ImageDraw.Draw(t)
    td.text((40 - td.textlength('Corsia', font=fl) / 2, 2), 'Corsia', font=fl, fill=(110, 100, 80, 255))
    t = t.rotate(90, expand=True)
    im.paste(t, (x0 + 10, y0 + 6), t)
    d.text((x0 + 44, y0 + 22), str(L), font=fn, fill=(110, 100, 80))
im.save(DST, quality=92)
small = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
small.save(DST.replace('.jpg', '_meta.jpg'), quality=90)
print('ok', im.size)
