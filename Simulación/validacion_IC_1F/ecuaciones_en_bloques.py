#!/usr/bin/env python
"""Escribe las ecuaciones de los filtros DENTRO de cada bloque (sin variables num_* / den_*).

Uso:  python ecuaciones_en_bloques.py ../_respaldo/Alimentador_BT4H_control_IC_editado_23dic_1515.plecs ../Alimentador_BT4H_control_IC.plecs
Parte del modelo guardado desde PLECS y conserva lo editado a mano (recuadros, posiciones, scopes).
Los filtros quedan en s, igual que en el papel; el resonante, en z. PLECS dibuja la ecuacion si el bloque es ancho.
"""
import sys, re
from plecs_io import *
ARB = leer(sys.argv[1]); P = ARB[0]; U = sch(get(sch(P), 'IC 1 + MR 1')); C = sch(get(U, 'Control IC')); I = sch(get(U, 'IC'))

def filtro(h, n, x, num, den, w):
    c = get(h, n); y = nums(attr(c, 'Position'))[1]
    setattr_(c, 'Type', 'TransferFunction'); setattr_(c, 'Position', f'[{x}, {y:g}]'); setattr_(c, 'Frame', f'[-{w}, -20; {w}, 20]')
    setparam(c, 'Numerator', num); setparam(c, 'Denominator', den)
    c.c = [q for q in c.c if not (q.c is not None and q.k == 'Parameter' and attr(q, 'Variable') == 'Ts')]
LPF, NOT = ('[w_c]', '[1 w_c]', 32), ('[1 0 w_N^2]', '[1 N_1 w_N^2]', 55)
filtro(C, 'APF', 220, '[-1 w_e]', '[1 w_e]', 40)
for q in 'PQ': filtro(C, f'LPF {q}', 475, *LPF); filtro(C, f'Notch {q}', 600, *NOT)
filtro(I, 'LPF P_DC', 895, *LPF); filtro(I, 'Notch P_DC', 1020, *NOT)

# ---- resonante: ganancia k_R + G(z), y se corre a la derecha lo que sigue
r = get(C, 'Resonante'); setattr_(r, 'Position', '[1905, 240]'); setattr_(r, 'Frame', '[-78, -20; 78, 20]')
setparam(r, 'Numerator', '[1 -2*r_R*c_e r_R^2]'); setparam(r, 'Denominator', '[1 -2*c_e 1]')
g = clon(get(C, 'i_o = -i_ac')); setattr_(g, 'Name', 'k_R', True); setattr_(g, 'Position', '[1790, 240]'); setattr_(g, 'Show', 'off'); setparam(g, 'K', 'k_R')
C.c.insert(C.c.index(r), g)
for n, x in (('v_L + v_g', 2025), ('+-V_lim', 2095), ('v_inv*', 2170)):
    c = get(C, n); setattr_(c, 'Position', f'[{x}, 245]')
for w in conns(C):
    if attr(w, 'SrcComponent') == 'e_i': setattr_(w, 'DstComponent', 'k_R', True)
def corre(n):
    for q in n.c:
        if q.c is not None: corre(q)
        elif q.k == 'Points' and '1868' in q.val(): q.v = q.val().replace('1868', '1996')
for w in conns(C): corre(w)
k = clon(next(w for w in conns(C) if attr(w, 'SrcComponent') == 'Resonante')); setattr_(k, 'SrcComponent', 'k_R', True); setattr_(k, 'DstComponent', 'Resonante', True); setattr_(k, 'DstTerminal', '1')
setattr_(k, 'SrcTerminal', '2'); k.c = [q for q in k.c if q.k != 'Points']; C.c.insert(C.c.index(conns(C)[-1]) + 1, k)

# ---- notas: ecuacion y valores, una por zona
def nota(h, x, y, *lin, titulo=None, col='#455A64'):
    t = (f'<p><span style=\\" font-size:10pt; font-weight:600; color:{col};\\">{titulo}</span></p>' if titulo else '') + \
        ''.join(f'<p><span style=\\" font-size:8pt; color:#37474F;\\">{l}</span></p>' for l in lin)
    h.c.append(N('Annotation', c=[N('Name', s_=f'<html><body>{t}</body></html>'), N('Position', v=f'[{x}, {y}]')]))
for a in [q for q in C.c if q.c is not None and q.k == 'Annotation']:
    if '>v_inv*<' in attr(a, 'Name'): setattr_(a, 'Position', '[2170, 223]')
    if '6 &middot;' in attr(a, 'Name'): setattr_(a, 'Position', '[1905, 180]')
for q in C.c:
    if q.c is not None and q.k == 'RectangleAnnotation' and attr(q, 'Position') == '[1860, 235]': setattr_(q, 'Position', '[1920, 235]'); setattr_(q, 'Width', '430')
i = lambda a, b: f'{a}<sub>{b}</sub>'
wc, wN, we, N1 = i('&omega;', 'c'), i('&omega;', 'N'), i('&omega;', 'e'), i('N', '1')
nota(C, 220, 568, f'APF(s) = ({we} &minus; s)/(s + {we})')
nota(C, 530, 226, f'LPF(s) = {wc}/(s + {wc}), {wc} = 2&pi;&middot;5')
nota(C, 530, 244, f'Notch(s) = (s&sup2; + {wN}&sup2;)/(s&sup2; + {N1}s + {wN}&sup2;), {wN} = {N1} = 2&pi;&middot;100')
nota(C, 1848, 298, f"G(z) = {i('k','R')}(z&sup2; &minus; 2{i('r','R')}{i('c','e')}z + {i('r','R')}&sup2;)/(z&sup2; &minus; 2{i('c','e')}z + 1), {i('c','e')} = cos({we}{i('T','s')})")
for a in [q for q in I.c if q.c is not None and q.k == 'Annotation']:       # titulos numerados, como en Control IC
    for v, n in (('Lado AC', 'A &middot; Lado AC'), ('Balance de potencia', 'B &middot; Balance de potencia'), ('Lado DC (', 'C &middot; Lado DC ('), ('Se&ntilde;ales al', 'D &middot; Se&ntilde;ales al'), ('Medici&oacute;n del', 'E &middot; Medici&oacute;n del')):
        q = next(z for z in a.c if z.k == 'Name')
        if '>' + v in q.s: q.s = q.s.replace('>' + v, '>' + n); break
vi, ia, io, vd, idc = i('v', 'inv'), i('i', 'ac'), i('i', 'o'), i('V', 'dc'), i('i', 'dc')
nota(I, 820, 345, f"{vi}* = {i('v','g')} + {i('R','f')}{io} + {i('L','f')} d{io}/dt, con {io} = &minus;{ia} (&gt; 0: el IC entrega)")
nota(I, 260, 580, f'{vd} {idc} = {vi} {ia}: lo que entra por AC sale por DC')
nota(I, 950, 632, f'LPF(s) = {wc}/(s + {wc}), {wc} = 2&pi;&middot;5')
nota(I, 950, 648, f'Notch(s) = (s&sup2; + {wN}&sup2;)/(s&sup2; + {N1}s + {wN}&sup2;), {wN} = {N1} = 2&pi;&middot;100')

# ---- parametros: solo constantes fisicas, nada de num_/den_
z = next(n for n in P.c if n.c is None and n.k == 'InitializationCommands')
t = z.s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
def cambia(a, b, s):
    global t
    i0 = t.index(a); j = t.index(b, i0); t = t[:i0] + s + t[j:]
cambia('%% Bloques nativos', 'w_e =', '%% Las ecuaciones estan escritas en cada bloque; aqui van solo sus constantes.\n%% Filtros y PLL en tiempo continuo (s); PI y resonante discretos a Ts (z).\n')
cambia('%% (1) APF', '%% (3) PI', '''%% (1) APF, pasa-todo:  APF(s) = (w_e - s)/(s + w_e)                      -> ganancia 1 y -90 grados a 50 Hz
%% (2) Pasa-bajos:      LPF(s) = w_c/(s + w_c)
%%     Notch:           Notch(s) = (s^2 + w_N^2)/(s^2 + N_1 s + w_N^2)    -> cero exacto en 100 Hz
w_c = 2*pi*5;                                    % corte del pasa-bajos [rad/s] (tau = 32 ms)
w_N = 2*w_e;                                     % frecuencia que elimina el Notch: 100 Hz [rad/s]
z_N = 0.5;  N_1 = 2*z_N*w_N;                     % amortiguamiento y ancho del Notch [rad/s]
''')
cambia('%% (6) Controlador', 'f_bw =', '''%% (6) Controlador resonante: G(z) = k_R (z^2 - 2 r_R c_e z + r_R^2)/(z^2 - 2 c_e z + 1)
c_e = cos(w_e*Ts);                               % coseno del angulo que avanza la red en una muestra
''')
cambia('num_R =', 'V_lim =', '')
assert not re.search(r'num_|den_', t); z.s = t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
def ordena(n):
    for q in n.c:
        if q.c is not None: ordena(q)
    if n.k == 'Schematic':
        o = {'Component': 1, 'Connection': 2}; n.c = sorted(n.c, key=lambda q: o.get(q.k, 3) if q.c is not None else 0)
ordena(P); escribir(ARB, sys.argv[2]); print('Escrito', sys.argv[2])
