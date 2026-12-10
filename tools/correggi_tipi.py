#!/usr/bin/env python3
"""Compila gli script con Godot e, per gli errori «Cannot infer the type», cambia := in = sulla riga indicata.
Uso: python3 tools/correggi_tipi.py GODOT"""
import re, subprocess, sys
godot = sys.argv[1]
for giro in range(30):
    out = subprocess.run([godot, '--headless', '--path', '.', '-s', 'tests/compila.gd'],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120).stdout
    out += ''
    errs = re.findall(r'Parse Error: (.*)\n\s+at: GDScript::reload \(res://(.*?):(\d+)\)', out)
    if not errs:
        print('nessun errore di compilazione'); break
    fatti = 0
    altri = set()
    for msg, f, ln in errs:
        if 'Cannot infer the type' in msg:
            righe = open(f).read().split('\n')
            i = int(ln) - 1
            if ':=' in righe[i]:
                righe[i] = righe[i].replace(':=', '=', 1); fatti += 1
                open(f, 'w').write('\n'.join(righe))
        else:
            altri.add((f, ln, msg))
    if not fatti:
        for a in sorted(altri)[:25]: print(*a)
        break
