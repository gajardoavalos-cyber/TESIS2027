#!/usr/bin/env python
"""Alimentador con varias micro-redes por fase y el lazo rapido cerrado, a partir del modelo discreto de 3 IC.
Uso: python hacer_lazo_rapido.py ../Alimentador_BT4H_3IC_discreto.plecs ../Alimentador_BT4H_lazo_rapido.plecs
"""
import sys, os
from plecs_bloques import *
ARB = leer(sys.argv[1]); P = ARB[0]; T = sch(P)
U = [('a', 1), ('a', 2), ('b', 1), ('b', 2), ('c', 1), ('c', 2)]; NOM = [f + str(k) for f, k in U]
tg = lambda t, x, y, k='From', d='right', n=None: (lambda b: (setparam(b, 'Visibility', '3'), b)[1])(tag(t, x, y, k, n, d))
paso = lambda n, x, y, t, a='0', b='1': bloque('Step', n, x, y, show='on', Time=t, Before=a, After=b, DataType=10)
cte = lambda n, x, y, v: bloque('Constant', n, x, y, frame='[-15, -10; 15, 10]', Value=v, DataType=10)
sat = lambda n, x, y, lo, hi, **k: bloque('Saturation', n, x, y, UpperLimit=hi, LowerLimit=lo, **k)
def sub(nombre, x, y, w, h, izq, der, L, icono, abajo=(), arriba=(), **k):
    """Subsistema: izq/der/abajo = [(indice, coordenada, tipo)]; los nombres de los terminales salen de los puertos internos"""
    pos = {}
    for i, v, t in izq: pos[i] = (t, -w, v, 'left')
    for i, v, t in der: pos[i] = (t, w, v, 'right')
    for i, v, t in abajo: pos[i] = (t, v, h, 'down')
    c = subsistema(nombre, x, y, f'[-{w}, -{h}; {w}, {h}]', [term(*pos[i]) for i in sorted(pos)], L, **k)
    mascara(c, [], '', icono[0], icono[1]); return c
AZ = "Icon:color({light = {31, 95, 175}, dark = {120, 178, 245}})\n"; VE = "Icon:color({light = {46, 125, 50}, dark = {129, 199, 132}})\n"

# =============================== 1. CONTROL DE UNA FASE: PI con anti-windup y reparto
def pi_():
    L = [puerto('Input', 'e', 1, 40, 100), puerto('Input', 'SP+', 2, 40, 240), puerto('Input', 'SP-', 3, 40, 290), puerto('Output', 'dP', 4, 660, 115),
         gan('Kp', 160, 100, 'Kp_lr', show='on'), suma('Kp e + x', 340, 105, '++'), minmax('min', 440, 110, 1), minmax('max', 540, 115, 2), gan('-1', 340, 290, '-1'),
         gan('Ki Ts', 160, 420, 'Ki_lr*Ts_lr', show='on'), suma('x + Ki Ts e', 260, 415, '++'), minmax('min x', 360, 420, 1), minmax('max x', 460, 425, 2), bloque('Delay', 'x[n+1]', 560, 425, show='on', N='1', X0='0', Ts='Ts_lr')]
    hilo(L, 'e', 1, ('Kp', 1), ('Ki Ts', 1), x=90); hilo(L, 'Kp', 2, ('Kp e + x', 2)); hilo(L, 'Kp e + x', 1, ('min', 2)); hilo(L, 'min', 1, ('max', 2)); hilo(L, 'max', 1, ('dP', 1))
    hilo(L, 'Ki Ts', 2, ('x + Ki Ts e', 3), x=210); hilo(L, 'x + Ki Ts e', 1, ('min x', 2)); hilo(L, 'min x', 1, ('max x', 2)); hilo(L, 'max x', 1, ('x[n+1]', 1))
    L.append(cable('SP+', 1, ('min x', 3, '310, 425'), ('min', 3, '400, 240; 400, 115'), pts='310, 240'))
    hilo(L, 'SP-', 1, ('-1', 1)); L.append(cable('-1', 2, ('max', 3, '500, 120'), ('max x', 3, '500, 350; 410, 350; 410, 430'), pts='500, 290'))
    L.append(cable('x[n+1]', 2, ('Kp e + x', 3, '620, 180; 290, 180; 290, 110'), ('x + Ki Ts e', 2, '620, 340; 220, 340; 220, 410'), pts='620, 425'))
    return L
def reparto():
    L = [puerto('Input', 'dP', 1, 40, 100), puerto('Input', 'P+', 2, 40, 165), puerto('Input', 'SP+', 3, 40, 230), puerto('Input', 'P-', 4, 40, 385), puerto('Input', 'SP-', 5, 40, 450), puerto('Output', 'dP_k', 6, 640, 195),
         sat('dP > 0', 160, 100, '0', 'inf', show='on'), sat('SP+ > 1 W', 160, 230, '1', 'inf'), prod('lambda+', 300, 105, '*/', show='on'), prod('x P+', 420, 110),
         sat('dP < 0', 160, 320, '-inf', '0', show='on'), sat('SP- > 1 W', 160, 450, '1', 'inf'), prod('lambda-', 300, 325, '*/', show='on'), prod('x P-', 420, 330), suma('+', 540, 195, '++')]
    hilo(L, 'dP', 1, ('dP > 0', 1), ('dP < 0', 1), x=100)
    for s, a in (('+', '>'), ('-', '<')):
        hilo(L, f'dP {a} 0', 2, (f'lambda{s}', 2)); hilo(L, f'SP{s}', 1, (f'SP{s} > 1 W', 1)); hilo(L, f'SP{s} > 1 W', 2, (f'lambda{s}', 3), x=240)
        hilo(L, f'lambda{s}', 1, (f'x P{s}', 2)); hilo(L, f'P{s}', 1, (f'x P{s}', 3), x=360)
    hilo(L, 'x P+', 1, ('+', 2), x=480); hilo(L, 'x P-', 1, ('+', 3), x=480); hilo(L, '+', 1, ('dP_k', 1)); return L
def fase(f, y):
    L = [puerto('Input', 'e', 1, 40, 75), puerto('Input', 'cap', 2, 40, 235), puerto('Output', 'dP_k', 3, 800, 130), zoh('Muestreo cap', 110, 235, Ts='Ts_lr'), demux('separa', 180, 235, 4), mux('P+ de cada IC', 280, 170, 2), mux('P- de cada IC', 280, 300, 2),
         suma('SP+', 360, 170, '+'), suma('SP-', 360, 300, '+'),
         sub('PI con anti-windup', 480, 95, 60, 40, [(1, -20, 'Input'), (2, 0, 'Input'), (3, 20, 'Input')], [(4, 0, 'Output')], pi_(), (('PI', 'dP = sat(Kp e + x); x[n+1] = sat(x + Ki Ts e). La banda es la capacidad libre de la fase.'), AZ + "Icon:text(0, -8, 'PI')\nIcon:line({-14, -14, 14}, {24, 16, 2})")),
         sub('Reparto', 690, 130, 60, 60, [(1, -35, 'Input'), (2, -10, 'Input'), (3, 10, 'Input'), (4, 30, 'Input'), (5, 50, 'Input')], [(6, 0, 'Output')], reparto(), (('Reparto', 'Cada IC aporta la misma fraccion de su capacidad libre.'), VE + "Icon:text(4, -50, 'Reparto')\nIcon:line({-14, -14}, {-6, 20})\nIcon:line({-4, -4}, {4, 20})\nIcon:line({-22, 6}, {20, 20})")),
         tg(f'dP_{f}', 600, 30, 'Goto')]
    hilo(L, 'e', 1, ('PI con anti-windup', 1)); hilo(L, 'cap', 1, ('Muestreo cap', 1)); hilo(L, 'Muestreo cap', 2, ('separa', 1))
    for t, (m, n), xx in ((2, ('P+ de cada IC', 2), 240), (3, ('P- de cada IC', 2), 225), (4, ('P+ de cada IC', 3), 250), (5, ('P- de cada IC', 3), 210)): hilo(L, 'separa', t, (m, n), x=xx)
    L.append(cable('P+ de cada IC', 1, ('SP+', 2), ('Reparto', 2, '320, 210; 580, 210; 580, 120'), pts='320, 170'))
    L.append(cable('P- de cada IC', 1, ('SP-', 2), ('Reparto', 4, '320, 340; 600, 340; 600, 160'), pts='320, 300'))
    L.append(cable('SP+', 1, ('PI con anti-windup', 2, '400, 95'), ('Reparto', 3, '400, 190; 590, 190; 590, 140'), pts='400, 170'))
    L.append(cable('SP-', 1, ('PI con anti-windup', 3, '410, 115'), ('Reparto', 5, '610, 300; 610, 180'), pts='410, 300'))
    hilo(L, 'PI con anti-windup', 4, ('Reparto', 1), (f'G_dP_{f}', 1), x=560); hilo(L, 'Reparto', 6, ('dP_k', 1))
    return sub(f'Fase {f}', 720, y, 60, 35, [(1, -15, 'Input'), (2, 15, 'Input')], [(3, 0, 'Output')], L, ((f'Fase {f}', 'PI con anti-windup + reparto entre los IC de la fase'), AZ + f"Icon:text(0, -14, 'Fase {f}')\nIcon:text(4, 12, 'PI + reparto', 'FontSize', 8)"))

# =============================== 2. LAZO RAPIDO: error de cada fase respecto del promedio
def lazo():
    L = [puerto('Input', 'P_fase', 1, 40, 170), zoh('Muestreo Ts_lr', 120, 170, Ts='Ts_lr', show='on'), suma('suma de fases', 200, 250, '+'), gan('entre 3', 270, 250, '1/3', show='on'), suma('e = P - Pm', 340, 175, '+-', show='on'),
         paso('Activa el lazo', 340, 80, 't_lazo'), prod('activo', 430, 180), demux('e por fase', 500, 180, 3), tg('Pm', 340, 310, 'Goto')]
    hilo(L, 'P_fase', 1, ('Muestreo Ts_lr', 1)); L.append(cable('Muestreo Ts_lr', 2, ('e = P - Pm', 2), ('suma de fases', 2, '160, 250'), pts='160, 170')); hilo(L, 'suma de fases', 1, ('entre 3', 1))
    L.append(cable('entre 3', 2, ('e = P - Pm', 3, '305, 180'), ('G_Pm', 1, '305, 310'), pts='305, 250')); L.append(cable('e = P - Pm', 1, ('activo', 3, '390, 175; 390, 185'))); hilo(L, 'Activa el lazo', 1, ('activo', 2), x=400); hilo(L, 'activo', 1, ('e por fase', 1))
    for i, (f, y) in enumerate((('a', 100), ('b', 230), ('c', 360))):
        L += [fase(f, y), puerto('Input', f'cap_{f}', i + 2, 595, y + 15), puerto('Output', f'dP_{f}', i + 5, 860, y)]
        hilo(L, 'e por fase', i + 2, (f'Fase {f}', 1), x=(530, 540, 530)[i]); hilo(L, f'cap_{f}', 1, (f'Fase {f}', 2)); hilo(L, f'Fase {f}', 3, (f'dP_{f}', 1))
    return L

# =============================== 3. CONSIGNA DE CADA IC: plan + aporte, y la capacidad libre que informa
def consigna(n, i, x, y):
    L = [puerto('Input', 'dP', 1, 40, 60), bloque('Clock', 'Reloj', 40, 150), bloque('Lookup1D', 'Plan P0', 130, 150, show='on', mas=(('x', 't_plan'), ('f(x)', f'P0_{n}'), ('ZeroCrossingSignals', 2))), cte('F', 130, 230, f'F_{n}'), cte('Q = 0', 340, 330, '0'),
         suma('P0 + dP', 340, 65, '++'), suma('P+ = F - P0', 340, 155, '+-', show='on'), suma('P- = F + P0', 340, 235, '++', show='on'), mux('cap libre', 430, 190, 2),
         puerto('Output', 'P*', 2, 540, 65), puerto('Output', 'Q*', 3, 540, 330), puerto('Output', 'cap', 4, 540, 190), tg(f'Pref_{n}', 540, 20, 'Goto')]
    hilo(L, 'dP', 1, ('P0 + dP', 2)); hilo(L, 'Reloj', 1, ('Plan P0', 1)); hilo(L, 'P0 + dP', 1, ('P*', 1), (f'G_Pref_{n}', 1), x=480)
    L.append(cable('Plan P0', 2, ('P0 + dP', 3, '220, 70'), ('P+ = F - P0', 3, '220, 160'), ('P- = F + P0', 3, '220, 240'), pts='220, 150'))
    L.append(cable('F', 1, ('P+ = F - P0', 2, '260, 150'), ('P- = F + P0', 2), pts='260, 230'))
    hilo(L, 'P+ = F - P0', 1, ('cap libre', 2), x=390); hilo(L, 'P- = F + P0', 1, ('cap libre', 3), x=390); hilo(L, 'cap libre', 1, ('cap', 1)); hilo(L, 'Q = 0', 1, ('Q*', 1))
    return sub(f'Consigna IC {n}', x, y, 55, 30, [(1, 0, 'Input')], [(4, 0, 'Output')], L, (('Consigna del IC', 'P* = plan P0 + aporte dP del lazo rapido. Informa su capacidad libre: P+ = F - P0 y P- = F + P0.'), "Icon:text(0, -14, 'P0 + dP')"), abajo=[(2, 0, 'Output'), (3, 20, 'Output')], show='off')

# =============================== 4. HOJA PRINCIPAL
IC, MR = clon(get(T, 'IC 1')), clon(get(T, 'Micro-red 1')); SC = clon(get(T, 'IC 1 (fase a)'))
RED = {'Tierra SE', 'va', 'vb', 'vc', *(p + q for p in ('i', 'G_i') for q in 'abcn'), *(p + q + r for p in 'RL' for q in '12' for r in 'abcn')}
R0 = get(T, 'Carga a')
def usa(w):
    n = [q for q in w.c if q.c is None and q.k == 'DstComponent'] ; r = [v.val() for v in n]
    for b in w.c:
        if b.c is not None and b.k == 'Branch': r += usa(b)
    return r
T.c = [q for q in T.c if q.c is None or (q.k == 'Component' and attr(q, 'Name') in RED) or q.k == 'Annotation' or (q.k == 'Connection' and attr(q, 'SrcComponent') in RED and set(usa(q)) <= RED)]
W = lambda src, st, pts, *ram: N('Connection', c=[N('Type', v='Wire'), N('SrcComponent', s_=src), N('SrcTerminal', v=str(st)), N('Points', v=f'[{pts}]')] + list(ram))
B = lambda pts, *h: N('Branch', c=[N('Points', v=f'[{pts}]')] + list(h))
D = lambda n, k, pts=None: N('Branch', c=([N('Points', v=f'[{pts}]')] if pts else []) + [N('DstComponent', s_=n), N('DstTerminal', v=str(k))])
X = [900 + 385 * i for i in range(6)]; YF = dict(a=400, b=460, c=520); YN = 600; YR = 690
def carga(n, x, R): c = clon(R0); setattr_(c, 'Name', n, True); setattr_(c, 'Position', f'[{x}, {YR}]'); setparam(c, 'R', R); return c
med = [puerto('Output', 'P_fase', 1, 460, 90)]
orig = get(sch(get(sch(leer(sys.argv[1])[0]), 'Mediciones')), 'va en cabecera')
for i, f in enumerate('abc'):
    c = clon(orig); setattr_(c, 'Name', f'v{f} en cabecera', True); setattr_(c, 'Position', f'[60, {50 + 40 * i}]'); med += [c, tg(f'i{f}', 60, 190 + 30 * i)]
    for q in c.c:
        if q.k == 'Parameter' and attr(q, 'Value') == 'phi_a': setattr_(q, 'Value', f'phi_{f}', True)
prom = lambda n, x, y: bloque('DiscreteMean', n, x, y, show='on', x0='0', ts='Ts', ns='N_m')
med += [mux('v', 150, 90, 3), mux('i', 150, 220, 3), prod('v i', 250, 95), prom('promedio 1 ciclo', 340, 95), tg('P_fase', 460, 150, 'Goto')]
for i, f in enumerate('abc'): hilo(med, f'v{f} en cabecera', 1, ('v', i + 2), x=110); hilo(med, f'F_i{f}', 1, ('i', i + 2), x=110)
hilo(med, 'v', 1, ('v i', 2)); hilo(med, 'i', 1, ('v i', 3), x=200); hilo(med, 'v i', 1, ('promedio 1 ciclo', 1)); setattr_(med[0], 'Position', '[460, 95]'); hilo(med, 'promedio 1 ciclo', 2, ('P_fase', 1), ('G_P_fase', 1), x=400)
MED = sub('Medicion en la cabecera', 130, 105, 55, 30, [], [(1, 0, 'Output')], med, (('Medicion en la cabecera', 'P de cada fase en la S/E: promedio de v i en un ciclo'), "Icon:text(-20, 0, 'v i')"))
LAZ = sub('Lazo rapido', 480, 180, 90, 100, [(1, -75, 'Input'), (2, -25, 'Input'), (3, 25, 'Input'), (4, 75, 'Input')], [(5, -60, 'Output'), (6, 0, 'Output'), (7, 60, 'Output')], lazo(),
          (('Lazo rapido', 'Mide P de cada fase en la cabecera y la lleva al promedio de las tres repartiendo la correccion entre los IC de la fase'), VE + "Icon:text(5, -78, 'Lazo rapido')\nIcon:line({-22, -10, 2, 14, 32}, {-40, -22, -10, -4, -2})\nIcon:line({-22, -10, 2, 14, 32}, {10, 4, 1, 0, -1})\nIcon:line({-22, -10, 2, 14, 32}, {40, 20, 8, 3, 0})"), show='off')
L = [MED, LAZ]
for i, f in enumerate('abc'):
    y = 155 + 50 * i
    L += [mux(f'cap {f}', 330, y, '[2 2]'), tg(f'cap_{f}1', 250, y - 12), tg(f'cap_{f}2', 250, y + 12), demux(f'dP {f}', 620, 120 + 60 * i, 2), tg(f'dP_{f}1', 700, 108 + 60 * i, 'Goto'), tg(f'dP_{f}2', 700, 132 + 60 * i, 'Goto')]
    for k in (1, 2): hilo(L, f'F_cap_{f}{k}', 1, (f'cap {f}', k + 1), x=290); hilo(L, f'dP {f}', k + 1, (f'G_dP_{f}{k}', 1), x=655)
hilo(L, 'Medicion en la cabecera', 1, ('Lazo rapido', 1))
for i, f in enumerate('abc'): hilo(L, f'cap {f}', 1, ('Lazo rapido', i + 2)); hilo(L, 'Lazo rapido', i + 5, (f'dP {f}', 1))
for i, n in enumerate(NOM):
    x = X[i]; a, m = clon(IC), clon(MR); setattr_(a, 'Name', f'IC {n}', True); setattr_(a, 'Position', f'[{x}, 245]'); setattr_(m, 'Name', f'Micro-red {n}', True); setattr_(m, 'Position', f'[{x + 220}, 235]')
    h = sch(m); setparam(get(h, 'V_th'), 'Value', f'V_th_{n}'); setparam(get(h, 'Rth'), 'R', f'R_th_{n}'); setparam(get(h, 'C_bus'), 'C', f'C_bus_{n}'); setparam(get(h, 'C_bus'), 'v_init', f'V_th_{n}')
    L += [a, m, consigna(n, i, x - 35, 100), tg(f'dP_{n}', x - 125, 100), tg(f'cap_{n}', x + 60, 100, 'Goto'), tg(f'med_{n}', x + 105, 275, 'Goto')]
    c = f'Consigna IC {n}'; hilo(L, f'F_dP_{n}', 1, (c, 1)); hilo(L, c, 4, (f'G_cap_{n}', 1)); hilo(L, f'IC {n}', 7, (f'G_med_{n}', 1))
    L += [cable(c, 2, (f'IC {n}', 1)), cable(c, 3, (f'IC {n}', 2)), cable(f'IC {n}', 5, (f'Micro-red {n}', 1), tipo='Wire'), cable(f'IC {n}', 6, (f'Micro-red {n}', 2), tipo='Wire')]
XC = {f: X[2 * i + 1] + 60 for i, f in enumerate('abc')}; XE = XC['a'] + 160
L += [carga(f'Carga {f}', XC[f], f'R_nog_{f}') for f in 'abc'] + [carga('Carga a extra', XE, 'R_ent_a')]
L += [bloque('Switch', 'Interruptor', XE, 640, 'down', show='on', lab='east', s_init='0', SwitchModel='1', f_grid='0'), paso('Entra la carga', XE - 60, 750, 't_carga')]
setattr_(get(N('', c=L), 'Entra la carga'), 'Position', f'[{XE - 70}, 745]')
L.append(cable('Entra la carga', 1, ('Interruptor', 3, f'{XE - 45}, 745; {XE - 45}, 640')))
for i, f in enumerate('abc'):
    x1, x2 = X[2 * i] - 45, X[2 * i + 1] - 45; fin = [D(f'Carga {f}', 1)] if f != 'a' else [D('Carga a', 1), B(f'{XE}, {YF[f]}', D('Interruptor', 2))]
    cola = B(f'{XC[f]}, {YF[f]}', *fin) if f == 'a' else D(f'Carga {f}', 1, f'{XC[f]}, {YF[f]}')
    L.append(W(f'L2{f}', 2, f'{x1}, {YF[f]}', D(f'IC {f}1', 3), B(f'{x2}, {YF[f]}', D(f'IC {f}2', 3), cola)))
L.append(cable('Interruptor', 1, ('Carga a extra', 1), tipo='Wire'))
# neutro: de izquierda a derecha, cada IC y cada carga
nodos = sorted([(X[i] - 25, f'IC {n}', 4, None) for i, n in enumerate(NOM)] + [(XC[f] + 40, f'Carga {f}', 2, f'{XC[f] + 40}, 740; {XC[f]}, 740') for f in 'abc'] + [(XE + 40, 'Carga a extra', 2, f'{XE + 40}, 740; {XE}, 740')], key=lambda q: q[0])
def neutro(q):
    x, n, k, pts = q[0]; h = [D(n, k, pts)]
    if len(q) == 2: x2, n2, k2, p2 = q[1]; h.append(D(n2, k2, f'{x2}, {YN}' + (f'; {p2}' if p2 else '')))
    elif len(q) > 2: h.append(B(f'{q[1][0]}, {YN}', *neutro(q[1:])))
    return h
L.append(W('L2n', 2, f'{nodos[0][0]}, {YN}', *neutro(nodos)))

# =============================== 5. SCOPES
sen = []; y = 40
def grupo(tags, sal, w=None):
    global y
    k = len(tags)
    for i, t in enumerate(tags): sen.append(tg(t, 60, y + 25 * i, n=f'F_{sal}_{i}'))
    ym = y + 12.5 * (k - 1); sen.extend([mux(f'Mux_{sal}', 160, f'{ym:g}', w or k), tg(sal, 260, f'{ym:g}', 'Goto')])
    for i in range(k): hilo(sen, f'F_{sal}_{i}', 1, (f'Mux_{sal}', i + 2), x=110)
    hilo(sen, f'Mux_{sal}', 1, (f'G_{sal}', 1)); y += 25 * k + 30
grupo(['P_fase', 'Pm'], 'sc_P', '[3 1]'); grupo(['dP_a', 'dP_b', 'dP_c'], 'sc_dP')
for f in 'abc': grupo([f'Pref_{f}1', f'Pref_{f}2', f'Pic_{f}1', f'Pic_{f}2'], f'sc_{f}')
grupo([f'Vdc_{n}' for n in NOM], 'sc_Vdc')
sen += [tg('in', 60, y), math('i^2', 140, y, 1), prom('promedio', 220, y), math('raiz', 300, y, 2), tg('sc_In', 380, y, 'Goto')]
for a, t, b, u in (('F_in', 1, 'i^2', 2), ('i^2', 1, 'promedio', 1), ('promedio', 2, 'raiz', 2), ('raiz', 1, 'G_sc_In', 1)): hilo(sen, a, t, (b, u))
for i, n in enumerate(NOM):
    yy = 80 + 100 * i; sen += [tg(f'med_{n}', 480, yy), demux(f'med {n}', 560, yy, 4), tg(f'Pic_{n}', 650, yy - 25, 'Goto'), tg(f'Vdc_{n}', 650, yy + 5, 'Goto')]
    hilo(sen, f'F_med_{n}', 1, (f'med {n}', 1)); hilo(sen, f'med {n}', 2, (f'G_Pic_{n}', 1), x=600); hilo(sen, f'med {n}', 4, (f'G_Vdc_{n}', 1))
SEN = sub('Senales', 130, 200, 55, 20, [], [], sen, (('Senales para los scopes', 'Agrupa las mediciones de los scopes'), "Icon:text(0, 0, 'tags -> scopes')"), show='off')
L.append(SEN)
def scope(n, x, y, ejes):
    c = clon(SC); setattr_(c, 'Name', n, True); setattr_(c, 'Position', f'[{x}, {y}]'); ax = [q for q in c.c if q.k == 'Axis']; fo = [q for q in next(q for q in c.c if q.k == 'Fourier').c if q.k == 'Axis']
    for q, r, (t, s) in zip(ax, fo, ejes):
        for z in q.c + r.c:
            if z.k == 'Signals': z.v = '{' + ', '.join(f'"{v}"' for v in s) + '}'
        setattr_(q, 'Name', t, True)
    return c
XS = 420
L += [scope('Lazo rapido (scope)', XS, 800, [('P por fase en la cabecera [W]', ['P_a', 'P_b', 'P_c', 'promedio']), ('Correccion dP por fase [W]', ['dP_a', 'dP_b', 'dP_c']), ('I_n rms [A]', ['I_n']), ('V_dc de cada micro-red [V]', NOM)]),
      scope('Aporte de cada IC', XS + 280, 800, [(f'Fase {f}: P [W] (> 0 entrega)', [f'P* {f}1', f'P* {f}2', f'P {f}1', f'P {f}2']) for f in 'abc'] + [('I_n rms [A]', ['I_n'])])]
for s, xx, tt in (('Lazo rapido (scope)', XS, ['sc_P', 'sc_dP', 'sc_In', 'sc_Vdc']), ('Aporte de cada IC', XS + 280, ['sc_a', 'sc_b', 'sc_c', 'sc_In'])):
    for i, t in enumerate(tt): nm = f'F_{s[0]}_{t}'; L.append(tg(t, xx - 110, 755 + 30 * i, n=nm)); hilo(L, nm, 1, (s, i + 1), x=xx - (45 if i in (0, 3) else 60))
T.c += L

# =============================== 6. INICIALIZACION
ini = texto_init(P); t = des_(ini.s)
def corta(a, b, s):
    global t
    i = t.index(a); j = t.index(b, i) if b else len(t); t = t[:i] + s + t[j:]
corta('%% ---------- 2. MICRO', '%% ---------- 3. IC', '''%% ---------- 2. MICRO-REDES (Thevenin visto desde cada IC) -------------
%% V_th [V], R_th [Ohm] (droop), C_bus [F] y F: potencia firme que cada una puede entregar o tomar [W]
%% Para agregar otra: copiar IC + micro-red + consigna, darle aqui sus valores y sumarla a su fase en el lazo rapido.
V_th_a1 = 400;  R_th_a1 = 0.8;  C_bus_a1 = 4.7e-3;  F_a1 = 3000;
V_th_a2 = 400;  R_th_a2 = 1.6;  C_bus_a2 = 2.2e-3;  F_a2 = 1500;
V_th_b1 = 400;  R_th_b1 = 1.0;  C_bus_b1 = 3.3e-3;  F_b1 = 2000;
V_th_b2 = 395;  R_th_b2 = 1.6;  C_bus_b2 = 2.2e-3;  F_b2 = 1000;
V_th_c1 = 400;  R_th_c1 = 0.8;  C_bus_c1 = 4.7e-3;  F_c1 = 2500;
V_th_c2 = 390;  R_th_c2 = 0.8;  C_bus_c2 = 3.3e-3;  F_c2 = 2500;

''')
corta('%% Consigna de potencia reactiva', '%% ---------- 4.', '\n')
corta('%% ---------- 6.', None, '''P_ent_a = 1500;  R_ent_a = Vg_rms^2/P_ent_a;           % carga extra de la fase a, entra en t_carga [W]

%% ---------- 6. LAZO RAPIDO --------------------------------------------
%%  (1) P_fase = promedio de un ciclo de v i en la cabecera      (2) e = P_fase - promedio de las tres fases
%%  (3) dP = sat(Kp e + x),  x[n+1] = sat(x + Ki Ts e),  banda [-suma P-, suma P+] de la fase
%%  (4) dP_k = dP P+_k/suma P+  si dP > 0;  dP P-_k/suma P-  si dP < 0    (5) P*_k = P0_k + dP_k
Ts_lr = 1e-3;              % periodo del lazo [s] (multiplo entero de Ts)
Kp_lr = 0.5;  Ki_lr = 5;   % tau = (1 + Kp)/Ki = 0.3 s.  Con Ts_lr cerca de 1 s hay que bajar Ki a 1.5 o menos

%% ---------- 7. ENSAYO -------------------------------------------------
%%  0   - 0.4 s : lazo apagado          (desbalance base; los PLL enganchan)
%%  0.4 - 2.0 s : lazo encendido        (las tres fases llegan al promedio)
%%  2.0 - 3.6 s : entran 1500 W en la fase a
%%  3.6 - 5.2 s : el plan del IC c1 pasa de 0 a 1000 W y el lazo lo compensa
Tsim = 5.2;  t_lazo = 0.4;  t_carga = 2.0;  t_c = 3.6;
t_plan = [0 t_c t_c+1e-4 1e6];
P0_a1 = [0 0 0 0];  P0_a2 = [0 0 0 0];  P0_b1 = [0 0 0 0];  P0_b2 = [0 0 0 0];
P0_c1 = [0 0 1000 1000];  P0_c2 = [0 0 0 0];               % plan de cada IC [W] (> 0 entrega)
''')
t = t.replace('CON TRES IC, UNO POR FASE (prueba de copiar y pegar)', 'CON 2 MICRO-REDES POR FASE Y LAZO RAPIDO').replace('control y mediciones a Ts.', 'control de los IC a Ts; lazo rapido a Ts_lr.')
i = t.index('V0   ='); t = t[:i] + t[t.index('%% ---------- 2.'):]; t = t.replace('%% ---------- 1. MUESTREO Y BUS DC ---------------------------------------', '%% ---------- 1. MUESTREO ------------------------------------------------').replace('%% ---------- 2. MICRO', '\n%% ---------- 2. MICRO')
ini.s = q_(t)
def ordena(n):
    for q in n.c:
        if q.c is not None: ordena(q)
    if n.k == 'Schematic': o = {'Component': 1, 'Connection': 2}; n.c = sorted(n.c, key=lambda q: o.get(q.k, 3) if q.c is not None else 0)
setattr_(P, 'Name', os.path.basename(sys.argv[2])[:-6], True); ordena(P); escribir(ARB, sys.argv[2]); print('Escrito', sys.argv[2])
