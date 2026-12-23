#!/usr/bin/env python
"""Arma el control del IC en UN solo subsistema, con bloques nativos y cables reales.

Uso:  python construir_control_IC.py ../_respaldo/Alimentador_BT4H_control_IC_base_18dic.plecs ../Alimentador_BT4H_control_IC.plecs
La base no se modifica. Los cambios de diseno se hacen aqui y se regenera la salida.
"""
import sys, os, re
from plecs_io import *

BASE, OUT = sys.argv[1], sys.argv[2]
ARB = leer(BASE); P = ARB[0]; TOP = sch(P)
UNI = get(TOP, 'IC 1 + MR 1'); IC = get(sch(UNI), 'IC')
CTL = next(c for c in comps(sch(UNI)) if attr(c, 'Name').startswith('Control IC'))

# ---------------------------------------------------------------- plantillas
TPL = {}
def recorre(s):
    for c in comps(s):
        t = attr(c, 'Type'); TPL.setdefault(t, c)
        if t == 'Subsystem': recorre(sch(c))
recorre(sch(CTL)); recorre(TOP)
TPL = {k: clon(v) for k, v in TPL.items()}

def bloque(tipo, nombre, x, y, show=True, lab='south', frame=None, dir=None, **p):
    c = clon(TPL[tipo])
    setattr_(c, 'Name', nombre, True); setattr_(c, 'Position', f'[{x}, {y}]')
    setattr_(c, 'Show', 'on' if show else 'off'); setattr_(c, 'LabelPosition', lab); setattr_(c, 'Flipped', 'off')
    if dir: setattr_(c, 'Direction', dir)
    if frame: setattr_(c, 'Frame', frame)
    for k, v in p.items(): setparam(c, k, str(v))
    return c

# medidas reales de PLECS: posicion de los terminales de Mux y Demux segun el numero de senales
OFF = {2: (-15, 15), 3: (-30, 0, 30), 4: (-30, -10, 10, 30)}; ALTO = {2: 20, 3: 35, 4: 35}

class Hoja:
    def __init__(s): s.c = []; s.w = []; s.a = []
    def b(s, tipo, nombre, x, y, **k): s.c.append(bloque(tipo, nombre, x, y, **k)); return nombre
    def gain(s, n, x, y, K, **k): return s.b('Gain', n, x, y, K=K, **k)
    def sum(s, n, x, y, sg, **k): return s.b('Sum', n, x, y, IconShape=1, Inputs=sg, **k)
    def prod(s, n, x, y, op='**', **k): return s.b('Product', n, x, y, IconShape=1, Inputs=op, **k)
    def math(s, n, x, y, op, **k): return s.b('Math', n, x, y, Operator={'square': 1, 'sqrt': 2}[op], **k)
    def trig(s, n, x, y, op, **k): return s.b('Trigonometry', n, x, y, Operator={'sin': 1, 'cos': 2}[op], Unit=1, **k)
    def sat(s, n, x, y, lo, hi, **k): return s.b('Saturation', n, x, y, LowerLimit=lo, UpperLimit=hi, **k)
    def dtf(s, n, x, y, num, den): return s.b('DiscreteTransferFunction', n, x, y, frame='[-40, -15; 40, 15]',
                                              Numerator=num, Denominator=den, Ts='Ts', X0=0)
    def const(s, n, x, y, v): return s.b('Constant', n, x, y, Value=v)
    def integ(s, n, x, y): return s.b('DiscreteIntegrator', n, x, y, ExternalReset=1, InitialConditionSource=1, x0=0,
                                      ShowStatePort=1, EnableWrapping=1, UpperLimit='inf', LowerLimit='-inf',
                                      IntegrationMethod=1, SampleTime='Ts')
    def pi(s, n, x, y, kp, ki, lim=None, kbc=None):
        return s.b('Reference', n, x, y, cont_type=3, par_source=1, kp=kp, ki=ki, kd=0, kf=1, ex_reset=1, x0_source=1, x0=0,
                   ex_sat=1, sat_lim=1, int_method=1, t_sample='Ts', up_limit=lim or 'inf', low_limit='-' + (lim or 'inf'),
                   aw_method=2 if kbc else 1, kbc=kbc or 1)
    def go(s, tag, x, y, pre='G_'): return s.b('Goto', pre + tag, x, y, show=False, dir='right', Tag=tag, Visibility=2)
    def fr(s, tag, x, y, pre='F_'): return s.b('From', pre + tag, x, y, show=False, dir='right', Tag=tag, Visibility=2)
    def mux(s, n, x, y, k, w=None): return s.b('SignalMux', n, x, y, show=False, dir='right', frame=f'[-2, -{ALTO[k]}; 7, {ALTO[k]}]', Width=w or k)
    def demux(s, n, x, y, k):       # Flipped = on: entrada a la izquierda, salidas a la derecha
        s.b('SignalDemux', n, x, y, show=False, dir='right', frame=f'[-7, -{ALTO[k]}; 2, {ALTO[k]}]', Width=k); setattr_(s.c[-1], 'Flipped', 'on')
    # el nombre del puerto se oculta (PLECS lo dibujaria encima del icono) y se escribe como nota en la hoja
    def ent(s, n, x, y, i, **k): s.nota(x, y - 22, None, '', n); return s.b('Input', n, x, y, show=False, dir='right', Index=i, **k)
    def sal(s, n, x, y, i, **k): s.nota(x, y - 22, None, '', n); return s.b('Output', n, x, y, show=False, dir='right', Index=i, **k)
    def cable(s, src, *arb, t=1, tipo='Signal'):
        """arb: puntos (x,y) y al final ('bloque', terminal) o una lista de ramas."""
        def rama(a):
            pts = [q for q in a if isinstance(q, tuple) and not isinstance(q[0], str)]; o = []
            if pts: o.append(N('Points', v='[' + '; '.join(f'{x}, {y}' for x, y in pts) + ']'))
            f = a[-1]
            if isinstance(f, list): o += [N('Branch', c=rama(r)) for r in f]
            else: o += [N('DstComponent', s_=f[0]), N('DstTerminal', v=str(f[1]))]
            return o
        s.w.append(N('Connection', c=[N('Type', v=tipo), N('SrcComponent', s_=src), N('SrcTerminal', v=str(t))] + rama(arb)))
    def nota(s, x, y, titulo=None, col='#37474F', *lin):
        h = ''
        if titulo: h += f'<p><span style=\\" font-size:10pt; font-weight:600; color:{col};\\">{titulo}</span></p>'
        for l in lin: h += f'<p><span style=\\" font-size:8pt; color:#37474F;\\">{l}</span></p>'
        s.a.append(N('Annotation', c=[N('Name', s_=f'<html><body>{h}</body></html>'), N('Position', v=f'[{x}, {y}]')]))
    def scope(s, n, x, y, ejes):
        c = clon(TPL['Scope']); k = len(ejes); h = 5 * k + 10
        setattr_(c, 'Name', n, True); setattr_(c, 'Position', f'[{x}, {y}]'); setattr_(c, 'Show', 'on')
        setattr_(c, 'Frame', f'[-15, -{h}; 15, {h}]'); setattr_(c, 'Axes', str(k), True)
        lst = lambda q: '{' + ', '.join(f'"{z}"' for z in q) + '}'
        base = lambda: [N('AutoScale', v='1'), N('MinValue', v='0'), N('MaxValue', v='1')]
        fin = lambda: [N('Untangle', v='0'), N('KeepBaseline', v='off'), N('BaselineValue', v='0')]
        o = []
        for it in c.c:
            if it.c is None and it.k in ('State', 'SavedViews', 'HeaderState', 'PlotPalettes'): continue
            if it.c is not None and it.k == 'Axis': continue
            if it.c is not None and it.k == 'Fourier':
                it.c = [q for q in it.c if not (q.c is not None and q.k == 'Axis')] + \
                       [N('Axis', c=[N('Name', s_='')] + base() + [N('Signals', v=lst(q))] + fin()) for _, q in ejes]
            o.append(it)
            if it.c is None and it.k == 'ShowLegend':
                o += [N('Axis', c=[N('Name', s_=e)] + base() + [N('Signals', v=lst(q)), N('SignalTypes', v='[ ]')] + fin()) for e, q in ejes]
        c.c = o; s.c.append(c); return n
    def poner(s, sub):
        q = sch(sub); q.c = [n for n in q.c if n.c is None] + s.c + s.w + s.a

# ================================================================ 1. parametros
INI = r'''%% ---------- 3b. CONTROL DEL IC (un solo subsistema) -------------------
%% Bloques nativos de PLECS, discretos a Ts (como se programaria en un DSP).
w_e = 2*pi*f_g;                      % frecuencia nominal [rad/s]
%% (1) APF, filtro pasa-todo: G(s) = -(s - w_e)/(s + w_e) -> ganancia 1 y -90 grados a 50 Hz
%%     Tustin con prewarping en w_e: G(z) = (a z + 1)/(z + a)
k_apf = w_e/tan(w_e*Ts/2);  a_apf = (w_e - k_apf)/(w_e + k_apf);
num_APF = [a_apf 1];  den_APF = [1 a_apf];
%% (2) Potencias: pasa-bajos G(s) = w_c/(s + w_c) y Notch en 2 w_e
w_c = 2*pi*5;                                    % corte del pasa-bajos [rad/s] (tau = 32 ms)
a_lp = w_c*Ts/(2 + w_c*Ts);  b_lp = (2 - w_c*Ts)/(2 + w_c*Ts);
num_LPF = [a_lp a_lp];  den_LPF = [1 -b_lp];
w_N = 2*w_e;  z_N = 0.5;  N1 = 2*z_N*w_N;        % Notch en 100 Hz, N2 = w_N, k_N = 1
k_n = w_N/tan(w_N*Ts/2);                         % prewarping: cero exacto en 100 Hz
n0 = k_n^2 + w_N^2;  n1 = 2*w_N^2 - 2*k_n^2;
d0n = k_n^2 + N1*k_n + w_N^2;  d2n = k_n^2 - N1*k_n + w_N^2;
num_N = [n0 n1 n0]/d0n;  den_N = [d0n n1 d2n]/d0n;
%% (3) PI de potencia: P = V^ Id/2  ->  Kp = 2/V^ y cero del PI sobre el polo del pasa-bajos
S_IC  = 6000;                                    % potencia aparente del IC [VA]
I_max = sqrt(2)*S_IC/Vg_rms;                     % amplitud maxima de corriente [A]
Id_max = 0.9*I_max;                              % parte para P [A]
Iq_max = sqrt(I_max^2 - Id_max^2);               % parte para Q [A]: Id^2 + Iq^2 <= I_max^2
Kp_P  = 2/Vg_pk;  Ki_P = Kp_P*w_c;               % [A/W], [A/(W s)]
Kbc_P = Ki_P/Kp_P;                               % anti-windup (back-calculation) [1/s]
%% (4) PLL monofasico: PI sobre el error de angulo xi
wn_pll = 2*pi*20;  zeta_pll = 0.707;             % ~20 Hz, amortiguamiento 0.707
Kp_pll = 2*zeta_pll*wn_pll;  Ki_pll = wn_pll^2;
%% (6) Controlador resonante en el plano z:
%%     G(z) = k_R (z^2 - 2 r_R cos(w_e Ts) z + r_R^2)/(z^2 - 2 cos(w_e Ts) z + 1)
f_bw = 800;                                      % ancho de banda del lazo de corriente [Hz]
k_R  = L_f*2*pi*f_bw;                            % ganancia [V/A]
r_R  = 0.996;                                    % radio de los ceros (< 1)
num_R = k_R*[1, -2*r_R*cos(w_e*Ts), r_R^2];  den_R = [1, -2*cos(w_e*Ts), 1];
V_lim = 380;                                     % tope de |v_inv*| [V], bajo el menor V_dc esperado (389 V)
%% Consigna de potencia reactiva del IC 1 (ensayo del canal Q)
t_q1  = [0 1.7 1.7001 1e6];
Q_IC1 = [0 0 2000 2000];                         % [var] (> 0: el IC entrega reactiva inductiva)

'''
nodo = next(n for n in P.c if n.c is None and n.k == 'InitializationCommands')
t = nodo.s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
t, k1 = re.subn(r'%% ---------- 3b\..*?(?=%% ---------- 4\.)', lambda m: INI, t, flags=re.S)
t, k2 = re.subn(r'%% Controlador PR \(proporcional.*?(?=%% ---------- 3b\.)', '', t, flags=re.S)     # PR anterior
t, k3 = re.subn(r'%%  Control del IC:[^\n]*', '%%  Control del IC: APF + PLL + P y Q + PI + resonante, en un solo subsistema. P* = P_IC (> 0 entrega).', t)
t, k4 = re.subn(r'N_q   =[^\n]*\n', '', t)
assert (k1, k2, k3, k4) == (1, 1, 1, 1), (k1, k2, k3, k4)
nodo.s = t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
setattr_(P, 'Name', os.path.splitext(os.path.basename(OUT))[0], True)

# ================================================================ 2. control: una sola hoja
h = Hoja()
# --- mediciones y APF
h.ent('v_g, i_ac', 40, 240, 2); h.demux('Demux_med', 90, 240, 2)
h.gain('i_o = -i_ac', 200, 255, -1); h.dtf('APF', 220, 660, 'num_APF', 'den_APF')
h.cable('v_g, i_ac', ('Demux_med', 1))
# v_g: a p, al bus de prealimentacion, al PLL y al APF
h.go('v_g', 190, 110)
h.cable('Demux_med', (130, 225), [
    [(130, 155), [[('p = v_g i_o', 2)], [(130, 110), ('G_v_g', 1)]]],
    [(130, 430), [[(1868, 430), (1868, 250), ('v_L + v_g', 3)],
                  [(130, 500), [[(380, 500), [[('v_a div V^', 2)], [(380, 550), ('v_a^2', 2)]]],
                                [(130, 660), ('APF', 1)]]]]]], t=2)
h.cable('Demux_med', ('i_o = -i_ac', 1), t=3)
h.go('i_o', 300, 205)
h.cable('i_o = -i_ac', (250, 255), [
    [(250, 205), ('G_i_o', 1)],
    [(340, 255), [[(340, 165), ('p = v_g i_o', 3)], [(340, 315), ('q = v_b i_o', 2)]]],
    [(250, 400), (1710, 400), (1710, 245), ('e_i', 3)]], t=2)
h.go('v_b', 350, 720)
h.cable('APF', (310, 660), [
    [(310, 325), ('q = v_b i_o', 3)],
    [(310, 720), ('G_v_b', 1)],
    [(380, 660), [[('v_b div V^', 3)], [(380, 610), ('v_b^2', 2)]]]], t=2)
# --- potencias P y Q, y PI de potencia
for c, nom, y, pin, idx, sal, lim in (('P', 'p = v_g i_o', 160, 'P*', 1, 'Id', 'Id_max'), ('Q', 'q = v_b i_o', 320, 'Q*', 4, 'Iq', 'Iq_max')):
    h.prod(nom, 400, y); h.dtf(f'LPF {c}', 500, y, 'num_LPF', 'den_LPF'); h.dtf(f'Notch {c}', 620, y, 'num_N', 'den_N')
    h.cable(nom, (f'LPF {c}', 1)); h.cable(f'LPF {c}', (f'Notch {c}', 1), t=2)
    h.sum(f'e_{c}', 780, y - 5, '+-'); h.ent(pin, 700, y - 50, idx); h.go(c, 735, y + 40)
    h.cable(f'Notch {c}', (690, y), [[(f'e_{c}', 3)], [(690, y + 40), (f'G_{c}', 1)]], t=2)
    h.cable(pin, (740, y - 50), (740, y - 10), (f'e_{c}', 2))
    h.pi(f'PI de {c}', 890, y - 5, 'Kp_P', 'Ki_P', lim, 'Kbc_P'); h.cable(f'e_{c}', (f'PI de {c}', 1))
    h.go(sal, 1025, y + 35)
    dst = ('Id cos(th)', 2) if c == 'P' else ('Iq sin(th)', 3)
    h.cable(f'PI de {c}', (985, y - 5), [[dst], [(985, y + 35), (f'G_{sal}', 1)]], t=2)
# --- PLL
h.math('v_a^2', 440, 550, 'square'); h.math('v_b^2', 440, 610, 'square'); h.sum('suma', 530, 580, '++')
h.math('raiz', 590, 580, 'sqrt'); h.sat('V^', 655, 580, '0.5*Vg_pk', 'inf')
h.cable('v_a^2', (490, 550), (490, 575), ('suma', 2)); h.cable('v_b^2', (490, 610), (490, 585), ('suma', 3))
h.cable('suma', ('raiz', 2)); h.cable('raiz', ('V^', 1))
h.prod('v_a div V^', 750, 505, '*/'); h.prod('v_b div V^', 750, 655, '/*'); h.go('Vpk', 745, 580)
h.cable('V^', (700, 580), [[(700, 510), ('v_a div V^', 3)], [(700, 650), ('v_b div V^', 2)], [('G_Vpk', 1)]], t=2)
h.trig('sin(th)', 840, 557, 'sin', lab='north'); h.trig('cos(th)', 840, 603, 'cos')
h.prod('a x sin', 940, 510); h.prod('b x cos', 940, 650)
h.cable('v_a div V^', ('a x sin', 2)); h.cable('v_b div V^', ('b x cos', 3))
h.cable('sin(th)', (890, 557), (890, 515), ('a x sin', 3), t=2); h.cable('cos(th)', (890, 603), (890, 645), ('b x cos', 2), t=2)
h.sum('xi', 1030, 580, '-+'); h.cable('a x sin', (985, 510), (985, 575), ('xi', 2)); h.cable('b x cos', (985, 650), (985, 585), ('xi', 3))
h.pi('PI del PLL', 1130, 580, 'Kp_pll', 'Ki_pll'); h.go('xi', 1110, 640)
h.cable('xi', (1065, 580), [[('PI del PLL', 1)], [(1065, 640), ('G_xi', 1)]])
h.const('w_e', 1130, 520, 'w_e'); h.sum('w', 1240, 575, '++'); h.go('w', 1310, 525)
h.cable('w_e', (1200, 520), (1200, 570), ('w', 2)); h.cable('PI del PLL', ('w', 3), t=2)
h.integ('th', 1330, 575); h.cable('w', (1275, 575), [[('th', 1)], [(1275, 525), ('G_w', 1)]])
# theta: vuelve al PLL (abajo) y sube a la referencia de corriente
h.trig('cos', 1480, 200, 'cos'); h.trig('sin', 1480, 280, 'sin')
h.cable('th', (1400, 575), [
    [(1400, 760), (800, 760), (800, 603), [[('cos(th)', 1)], [(800, 557), ('sin(th)', 1)]]],
    [(1400, 280), [[('sin', 1)], [(1400, 200), ('cos', 1)]]]], t=2)
# --- referencia de corriente
h.prod('Id cos(th)', 1580, 160); h.prod('Iq sin(th)', 1580, 310)
h.cable('cos', (1535, 200), (1535, 165), ('Id cos(th)', 3), t=2); h.cable('sin', (1535, 280), (1535, 305), ('Iq sin(th)', 2), t=2)
h.sum('i*', 1660, 235, '++')
h.cable('Id cos(th)', (1620, 160), (1620, 230), ('i*', 2)); h.cable('Iq sin(th)', (1620, 310), (1620, 240), ('i*', 3))
# --- control resonante de corriente
h.sum('e_i', 1740, 240, '+-'); h.go('iref', 1732, 185)
h.cable('i*', (1695, 235), [[('e_i', 2)], [(1695, 185), ('G_iref', 1)]])
h.dtf('Resonante', 1810, 240, 'num_R', 'den_R')
h.cable('e_i', ('Resonante', 1))
h.sum('v_L + v_g', 1900, 245, '++'); h.sat('+-V_lim', 1980, 245, '-V_lim', 'V_lim'); h.sal('v_inv*', 2060, 245, 3)
h.cable('Resonante', ('v_L + v_g', 2), t=2); h.cable('v_L + v_g', ('+-V_lim', 1)); h.cable('+-V_lim', ('v_inv*', 1), t=2)
# --- salida de medicion y scope (unicas senales por etiqueta)
h.fr('P', 1880, 90, 'F_med_'); h.fr('Q', 1880, 120, 'F_med_'); h.mux('Mux_med', 1940, 105, 2); h.sal('P, Q medidas', 2060, 105, 5)
h.cable('F_med_P', ('Mux_med', 2)); h.cable('F_med_Q', ('Mux_med', 3)); h.cable('Mux_med', ('P, Q medidas', 1))
SX, SY = 1980, 640
ejes = [('v_g, v_b, V^ [V]', ['v_g', 'v_b', 'V^'], ['v_g', 'v_b', 'Vpk']), ('xi', ['xi'], ['xi']), ('w [rad/s]', ['w'], ['w']),
        ('Id, Iq [A]', ['Id', 'Iq'], ['Id', 'Iq']), ('i [A]', ['i*', 'i_o'], ['iref', 'i_o'])]
h.scope('Scope del control', SX, SY, [(a, b) for a, b, _ in ejes])
for j, (y, (_, _, tg)) in enumerate(zip((510, 580, 640, 700, 760), ejes)):
    yt = SY - 20 + 10 * j; xq = {0: 1955, 1: 1940, 2: 0, 3: 1940, 4: 1955}[j]
    pts = [] if yt == y else [(xq, y), (xq, yt)]
    if len(tg) == 1: h.fr(tg[0], 1870, y, 'F_sc_'); src = f'F_sc_{tg[0]}'
    else:
        src = h.mux(f'Mux_sc{j+1}', 1890, y, len(tg))
        for i, q in enumerate(tg):
            h.fr(q, 1830, y + OFF[len(tg)][i], 'F_sc_'); h.cable(f'F_sc_{q}', (src, i + 2))
    h.cable(src, *pts, ('Scope del control', j + 1))
C = dict(apf='#6A1B9A', pq='#E77500', pi='#2E7D32', pll='#1F5FAF', ref='#00838F', res='#C62828')
h.nota(220, 615, '1 &middot; APF', C['apf'])
h.nota(510, 95, '2 &middot; Potencias P y Q', C['pq'])
h.nota(890, 95, '3 &middot; PI de potencia', C['pi'])
h.nota(560, 465, '4 &middot; PLL monof&aacute;sico', C['pll'])
h.nota(1510, 95, '5 &middot; Referencia de corriente', C['ref'])
h.nota(1850, 185, '6 &middot; Control resonante', C['res'])
h.nota(1000, 25, 'Control del IC: de P*, Q*, v_g e i_ac a v_inv*', '#37474F',
       'Se lee de izquierda a derecha: arriba, la potencia fija la amplitud de la corriente; abajo, el PLL fija su &aacute;ngulo; a la derecha, el resonante la impone.')
h.nota(1000, 800, None, '', 'Las etiquetas (v_g, i_o, P, Q, xi...) solo llevan se&ntilde;ales al scope y a la medici&oacute;n: el control va todo por cable.')
h.poner(CTL)
viejo = attr(CTL, 'Name'); CN = 'Control IC'
setattr_(CTL, 'Name', CN, True)
md = attr(CTL, 'MaskDisplay').replace('Control IC (tesis Espina)', 'Control del IC').replace("'PI P,Q'", "'PI'").replace("'PR'", "'Res.'").replace("'out'", "'P, Q'").replace("(15, 56, 'med')", "(15, 56, 'v, i')")
setattr_(CTL, 'MaskDisplay', md, True)

# ================================================================ 3. planta IC: senales ordenadas
s = sch(IC)
borra = {'V_dc, i_dc, v_g, i_ac (al control)', 'P_dc instantanea', 'G_icp_Pdc', 'P_dc = V_dc x i_dc', 'F_p_V', 'F_p_i', 'Mux_o', 'Scope',
         'F_o_V', 'F_o_idc', 'F_o_vg', 'F_o_iac', 'v_inv* (del control)', 'G_ic_vcmd', 'F_b_v', 'F_b_i', 'F_b_V', 'Vdc >= Vdc_min',
         'i_dc = v_inv x i_ac div V_dc', 'G_idc_cmd'}
def toca(n, q): return (n.c is None and n.k in ('SrcComponent', 'DstComponent') and n.s in q) or (n.c is not None and any(toca(z, q) for z in n.c))
s.c = [n for n in s.c if not (n.c is not None and ((n.k == 'Component' and attr(n, 'Name') in borra) or (n.k == 'Connection' and toca(n, borra)) or n.k == 'Annotation'))]
g = Hoja()
# (a) tension mandada por el control y balance de potencia
g.ent('v_inv*', 80, 440, 3); g.go('icp_v', 210, 400)
g.fr('icp_iac', 110, 480); g.fr('icp_Vdc', 110, 520); g.sat('V_dc min', 190, 520, 'Vdc_min', 'inf')
g.prod('i_dc = v_inv i_ac div V_dc', 320, 480, '**/'); g.go('icp_idc_cmd', 440, 480)
g.cable('v_inv*', (150, 440), [[(150, 400), ('G_icp_v', 1)], [(260, 440), (260, 470), ('i_dc = v_inv i_ac div V_dc', 2)]])
g.cable('F_icp_iac', ('i_dc = v_inv i_ac div V_dc', 3)); g.cable('F_icp_Vdc', ('V_dc min', 1))
g.cable('V_dc min', (260, 520), (260, 490), ('i_dc = v_inv i_ac div V_dc', 4), t=2); g.cable('i_dc = v_inv i_ac div V_dc', ('G_icp_idc_cmd', 1))
# (b) senales al control
g.fr('icp_vg', 620, 425); g.fr('icp_iac', 620, 455, 'F_c_'); g.mux('Mux_c', 690, 440, 2); g.sal('v_g, i_ac (al control)', 800, 440, 4)
g.cable('F_icp_vg', ('Mux_c', 2)); g.cable('F_c_icp_iac', ('Mux_c', 3)); g.cable('Mux_c', ('v_g, i_ac (al control)', 1))
# (c) medicion del lado DC
g.fr('icp_Vdc', 620, 520, 'F_m_'); g.fr('icp_idc', 620, 590, 'F_m_'); g.prod('V_dc i_dc', 730, 580)
g.gain('P_DC > 0 entrega', 810, 580, -1); g.dtf('LPF P_DC', 910, 580, 'num_LPF', 'den_LPF'); g.dtf('Notch P_DC', 1030, 580, 'num_N', 'den_N')
g.mux('Mux_m', 1130, 550, 2); g.sal('V_dc, P_DC (medidas)', 1230, 550, 5)
g.cable('F_m_icp_Vdc', (670, 520), [[(1100, 520), (1100, 535), ('Mux_m', 2)], [(670, 575), ('V_dc i_dc', 2)]])
g.cable('F_m_icp_idc', (690, 590), (690, 585), ('V_dc i_dc', 3)) ; g.cable('V_dc i_dc', ('P_DC > 0 entrega', 1))
g.cable('P_DC > 0 entrega', ('LPF P_DC', 1), t=2); g.cable('LPF P_DC', ('Notch P_DC', 1), t=2)
g.cable('Notch P_DC', (1100, 580), (1100, 565), ('Mux_m', 3), t=2); g.cable('Mux_m', ('V_dc, P_DC (medidas)', 1))
g.nota(260, 350, 'Balance de potencia del puente (sin p&eacute;rdidas)', '#455A64')
g.nota(700, 395, 'Se&ntilde;ales al control', '#455A64'); g.nota(900, 480, 'Medici&oacute;n del lado DC', '#455A64')
g.nota(170, 5, 'Lado DC (hacia la Micro-red)', '#455A64'); g.nota(820, 60, 'Lado AC (hacia la fase y el neutro)', '#455A64')
s.c += g.c + g.w + g.a
T = terms(IC); setattr_(T[4], 'Position', '[60, -74]'); setattr_(T[4], 'Direction', 'up')          # medicion DC: sale por arriba
setattr_(IC, 'MaskDisplay', attr(IC, 'MaskDisplay').replace("Icon:text(76, 20, 'P_dc')", "Icon:text(60, -58, 'DC')"), True)

# ================================================================ 4. unidad IC 1 + MR 1
s = sch(UNI)
fijos = {'IC', CN, 'Micro-red', 'P_IC*', 'L', 'N', 'med', 'Reloj Q', 'Perfil Q_IC(t)'}
s.c = [n for n in s.c if (n.c is None) or (n.k == 'Component' and attr(n, 'Name') in fijos) or (n.k == 'Connection' and attr(n, 'Type') == 'Wire')]
g = Hoja(); g.go('u_Pref', 170, 40); g.go('u_Qref', 250, 190)
g.cable('P_IC*', (100, 80), [[(370, 80), (CN, 1)], [(100, 40), ('G_u_Pref', 1)]])
g.cable('Reloj Q', ('Perfil Q_IC(t)', 1))
g.cable('Perfil Q_IC(t)', (230, 150), [[(230, 100), (330, 100), (CN, 4)], [(230, 190), ('G_u_Qref', 1)]], t=2)
g.cable(CN, ('IC', 3), t=3); g.cable('IC', (CN, 2), t=4)
g.mux('Mux_u', 580, 300, 2, '[2 2]')
g.cable(CN, (530, 190), (530, 285), ('Mux_u', 2), t=5); g.cable('IC', (460, 315), ('Mux_u', 3), t=5)
g.demux('Demux_u', 760, 200, 4)
g.cable('Mux_u', (690, 300), [[('med', 1)], [(690, 200), ('Demux_u', 1)]])
g.fr('u_Pref', 830, 105); g.fr('u_Qref', 830, 250)
g.mux('Mux_P', 900, 120, 2); g.mux('Mux_Q', 900, 205, 2)
g.scope('Scope IC + MR', 1020, 205, [('P_IC [W] (> 0 entrega)', ['consigna', 'medida']), ('Q_IC [var] (> 0 entrega)', ['consigna', 'medida']), ('V_dc [V]', ['V_dc'])])
g.cable('F_u_Pref', ('Mux_P', 2)); g.cable('Demux_u', (800, 170), (800, 135), ('Mux_P', 3), t=2)
g.cable('Demux_u', ('Mux_Q', 2), t=3)
g.cable('F_u_Qref', (870, 250), (870, 220), ('Mux_Q', 3))
g.cable('Demux_u', (790, 210), (790, 290), (970, 290), (970, 215), ('Scope IC + MR', 3), t=4)
g.cable('Mux_P', (970, 120), (970, 195), ('Scope IC + MR', 1)); g.cable('Mux_Q', ('Scope IC + MR', 2))
g.nota(400, 540, None, '', 'med = [P_IC, Q_IC, V_dc, P_DC] &middot; P, Q &gt; 0: el IC entrega a la fase &middot; P_DC &gt; 0: la Micro-red entrega al IC')
s.c += g.c + g.w + g.a
setattr_(get(s, 'med'), 'Position', '[760, 300]')
# scope Q: consigna abajo, medida arriba -> orden de leyenda
for n in get(s, 'Scope IC + MR').c:
    if n.c is not None and n.k == 'Axis' and attr(n, 'Name').startswith('Q_IC'): setattr_(n, 'Signals', '{"medida", "consigna"}')

# ================================================================ 5. Mediciones y nivel superior: cables rectos
M = get(TOP, 'Mediciones'); s = sch(M)
s.c = [n for n in s.c if not (n.k == 'Connection' and n.c is not None and attr(n, 'SrcComponent') == 'Demux IC 1')]
g = Hoja()
for i, q in enumerate(('G_Pic', 'G_Qac1', 'G_Vdc1', 'G_PDC1')):
    y = 905 + 20 * i; c = get(s, q); x = nums(attr(c, 'Position'))[0]; setattr_(c, 'Position', f'[{x:g}, {y}]'); g.cable('Demux IC 1', (q, 1), t=i + 2)
setattr_(get(s, 'Demux IC 1'), 'Flipped', 'on')
s.c += g.w
ref = nums(attr(get(s, 'F_Ia_x'), 'Position')); med = nums(attr(get(s, 'Ia^2'), 'Position')); b2 = nums(attr(get(s, 'Ib^2'), 'Position'))
setattr_(get(s, 'F_Ib_x'), 'Position', f'[{ref[0]:g}, {b2[1] + ref[1] - med[1]:g}]')

# fase c: el conductor llega recto a L2c; scopes de la derecha: cables en angulo recto y sin cruces
s = TOP
for w in conns(s):
    if attr(w, 'SrcComponent') == 'Carga c' and attr(w, 'Type') == 'Wire':
        setattr_(w, 'Points', '[1080, 520]')
        for b in w.c:
            if b.c is None: continue
            if attr(b, 'DstComponent') == 'L2c': b.c = [z for z in b.c if z.k != 'Points']
            else: setattr_(b, 'Points', '[1140, 520]')
pos = {attr(c, 'Name'): nums(attr(c, 'Position')) for c in comps(s)}
for c in comps(s):
    if attr(c, 'Type') != 'Scope': continue
    n = int(attr(c, 'Axes')); x, y = pos[attr(c, 'Name')]
    for w in conns(s):
        if attr(w, 'DstComponent') == attr(c, 'Name') and attr(w, 'Type') == 'Signal':
            j = int(attr(w, 'DstTerminal')) - 1; yt = y - 5 * n + 5 + 10 * j; ys = pos[attr(w, 'SrcComponent')][1]
            k = min(j, n - 1 - j); xq = x - 25 - 10 * k
            w.c = [z for z in w.c if z.k != 'Points']
            if yt != ys: w.c.insert(3, N('Points', v=f'[{xq:g}, {ys:g}; {xq:g}, {yt:g}]'))

# --------------------------------------------------------------- limpieza y salida
def limpia(n):
    for q in n.c:
        if q.c is not None: limpia(q)
        elif q.s and re.search(r'espina|enrique', q.s, re.I): raise SystemExit(f'queda un nombre en {q.k}: {q.s[:120]}')
limpia(P)
def ordena(n):
    for q in n.c:
        if q.c is not None: ordena(q)
    if n.k == 'Schematic':
        r = {'Component': 1, 'Connection': 2, 'Annotation': 3}
        n.c = sorted(n.c, key=lambda q: r.get(q.k, 0) if q.c is not None else 0)
ordena(P); escribir(ARB, OUT); print('Escrito', OUT)
