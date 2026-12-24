#!/usr/bin/env python
"""Revisa como se vera un .plecs al abrirlo: orientacion de bloques, cables rectos y textos duplicados en las mascaras.
Uso: python revisar_dibujo.py modelo.plecs
"""
import sys
from plecs_bloques import *
ARR = {'Sum', 'Product', 'Math', 'MinMax', 'Reference'}                  # derechos con Direction = up
DER = {'Gain', 'Saturation', 'Delay', 'ZeroOrderHold', 'DiscreteMean', 'DiscreteIntegrator', 'DiscreteTransferFunction', 'Trigonometry', 'Lookup1D', 'SignalMux', 'SignalDemux', 'Constant', 'Clock', 'SineGenerator', 'Step'}
ELE = {'Resistor', 'Inductor', 'Capacitor', 'Ammeter', 'Voltmeter', 'VoltageSource', 'CurrentSource', 'ACVoltageSource', 'Switch', 'Ground', 'Port'}
mal = []; nc = 0
def hoja(s, r):
    global nc
    d = {attr(c, 'Name'): c for c in comps(s)}; pos = {}
    for n, c in d.items():
        t, g = attr(c, 'Type'), attr(c, 'Direction'); p = attr(c, 'Position')
        if p in pos: mal.append(f'{r}/{n}: encima de {pos[p]}')
        pos[p] = n
        if t in ARR and g in ('right', 'left') or (t in DER and g not in ('right',) and n != 'Muestreo v_g, i_ac'): mal.append(f'{r}/{n}: {t} girado ({g})')
        if t == 'Subsystem':
            ic = set(re.findall(r"Icon:text\([^']*'([^']*)'", attr(c, 'MaskDisplay') or '')); h = sch(c)
            for q in comps(h):
                if attr(q, 'Type') in ('Input', 'Output', 'Port') and attr(q, 'Show') == 'on' and attr(q, 'Name') in ic: mal.append(f"{r}/{n}: '{attr(q, 'Name')}' sale dos veces en el icono")
            hoja(h, f'{r}/{n}')
    def fin(n, t): c = d[n]; return None if attr(c, 'Type') in ELE else tpos(c, int(t))
    def rama(m, p, w):
        global nc
        v = nums(attr(m, 'Points') or ''); 
        for q in zip(v[::2], v[1::2]):
            if p and abs(p[0] - q[0]) > .5 and abs(p[1] - q[1]) > .5: mal.append(f'{r}: tramo inclinado {p} -> {q} desde {w}')
            p = q
        if attr(m, 'DstComponent'):
            q = fin(attr(m, 'DstComponent'), attr(m, 'DstTerminal')); nc += 1
            if p and q and abs(p[0] - q[0]) > .5 and abs(p[1] - q[1]) > .5: mal.append(f"{r}: llegada inclinada {w} {p} -> {attr(m, 'DstComponent')} {q}")
        for b in m.c:
            if b.k == 'Branch' and b.c is not None: rama(b, p, w)
    for w in conns(s): rama(w, fin(attr(w, 'SrcComponent'), attr(w, 'SrcTerminal')), attr(w, 'SrcComponent'))
if __name__ == '__main__':
    hoja(sch(leer(sys.argv[1])[0]), ''); print(f'{sys.argv[1].split("/")[-1]}: {nc} extremos de cable, {len(mal)} detalles'); print('\n'.join(mal[:60]))
