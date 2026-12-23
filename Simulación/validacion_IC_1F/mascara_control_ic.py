#!/usr/bin/env python
"""Cambia SOLO el dibujo de la mascara de 'Control IC'.  Uso: python mascara_control_ic.py entrada.plecs salida.plecs [vista.png]"""
import sys, math
from plecs_io import *
L = []; V = []                                     # ordenes de PLECS (Lua) y su copia para la vista previa
n = lambda v: '{' + ', '.join(f'{q:g}' for q in v) + '}'
def color(c, o): L.append(f'Icon:color({{light = {n(c)}, dark = {n(o)}}})'); V.append(('c', c, o))
def linea(x, y): L.append(f'Icon:line({n(x)}, {n(y)})'); V.append(('l', x, y))
def relleno(x, y): L.append(f'Icon:patch({n(x)}, {n(y)})'); V.append(('p', x, y))
def texto(x, y, s, t, c, o): L.append(f"Icon:text({x}, {y}, '{s}', 'FontSize', {t}, 'Color', {{light = {n(c)}, dark = {n(o)}}})"); V.append(('t', x, y, s, t, c, o))
def caja(x0, y0, x1, y1, r=4):                     # rectangulo de esquinas redondeadas
    P = [(cx + r*math.cos(math.radians(a)), cy + r*math.sin(math.radians(a))) for cx, cy, a0 in ((x1-r, y1-r, 0), (x0+r, y1-r, 90), (x0+r, y0+r, 180), (x1-r, y0+r, 270)) for a in (a0, a0+30, a0+60, a0+90)]
    P.append(P[0]); return [round(p[0], 1) for p in P], [round(p[1], 1) for p in P]
W, K, G = (255, 255, 255), (55, 71, 79), (207, 216, 220)
color((0, 121, 107), (0, 137, 123)); relleno(*caja(-80, -46, 80, -27)); texto(0, -37, 'Control primario IC', 10, W, W)
T = [i/16 for i in range(17)]
for x0, nom, c, claro, osc, luz, f in (
    (-80, 'PI',  (46, 125, 50),  (232, 245, 233), (27, 61, 32),  (129, 199, 132), lambda t: 0 if t < .12 else 1 - math.exp(-(t - .12)*6)),
    (-32, 'PLL', (31, 95, 175),  (227, 238, 250), (20, 46, 84),  (120, 178, 245), None),
    (16,  'Res.', (198, 40, 40),  (253, 234, 234), (84, 26, 26),  (244, 143, 143), lambda t: .5 + .5*math.sin(2*math.pi*t))):
    b = caja(x0, -19, x0 + 42, 37); color(claro, osc); relleno(*b); color(c, luz); linea(*b)
    if f: x = [round(x0 + 7 + 28*t, 1) for t in T]; y = [round(12 - 22*f(t), 1) for t in T]
    else: x = [x0 + 7 + q for q in (0, 9.3, 9.3, 18.6, 18.6, 28)]; y = [12, -10, 12, -10, 12, -10]       # theta: diente de sierra
    linea(x, y); linea(x, [round(q + .7, 1) for q in y]); texto(x0 + 21, 26, nom, 10, c, luz)
for x, y, s in ((-15, -56, 'P*'), (-55, -56, 'Q*'), (-45, 55, 'v*'), (15, 55, 'v, i'), (71, 10, 'P, Q')): texto(x, y, s, 8, K, G)
ARB = leer(sys.argv[1]); c = get(sch(get(sch(ARB[0]), 'IC 1 + MR 1')), 'Control IC')
setattr_(c, 'MaskDisplay', '\\n'.join(L), True); escribir(ARB, sys.argv[2])
if len(sys.argv) > 3:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    fig, ax = plt.subplots(1, 2, figsize=(14, 5.6)); h = lambda q: tuple(z/255 for z in q)
    for a, m in zip(ax, (0, 1)):
        a.set_facecolor('k' if m else 'w'); a.set_xlim(-100, 100); a.set_ylim(80, -80); a.set_aspect('equal'); a.set_xticks([]); a.set_yticks([])
        a.plot([-85, 85, 85, -85, -85], [-65, -65, 65, 65, -65], c='w' if m else 'k', lw=1); col = 'k'
        for q in V:
            if q[0] == 'c': col = h(q[1 + m])
            elif q[0] == 'l': a.plot(q[1], q[2], c=col, lw=2)
            elif q[0] == 'p': a.fill(q[1], q[2], color=col, lw=0)
            else: a.text(q[1], q[2], q[3], fontsize=q[4]*2.4, color=h(q[5 + m]), ha='center', va='center')
    fig.savefig(sys.argv[3], dpi=80, bbox_inches='tight')
