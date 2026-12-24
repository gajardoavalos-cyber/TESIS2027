#!/usr/bin/env python
"""Pasa el alimentador a tiempo discreto y deja el IC + su control en UN bloque copiable (mascara con parametros).
Uso: python hacer_discreto.py entrada.plecs salida_1IC.plecs salida_3IC.plecs
"""
import sys, re, os
from plecs_io import *
ARB = leer(sys.argv[1]); P = ARB[0]; T = sch(P)
import unicodedata
q_ = lambda t: unicodedata.normalize('NFKD', t).encode('ascii', 'ignore').decode().replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
def bloque(tipo, nombre, x, y, d='right', fl='off', show='off', lab='south', frame=None, mas=(), **par):
    c = [N('Type', v=tipo), N('Name', s_=nombre), N('Show', v=show), N('Position', v=f'[{x}, {y}]'), N('Direction', v=d), N('Flipped', v=fl), N('LabelPosition', v=lab)]
    if frame: c.append(N('Frame', v=frame))
    for k, v in [*par.items(), *mas]: c.append(N('Parameter', c=[N('Variable', s_=k), N('Value', s_=str(v)), N('Show', v='off')]))
    return N('Component', c=c)
def cable(src, st, *dst, tipo='Signal', pts=None):       # dst: (bloque, terminal[, puntos])
    c = [N('Type', v=tipo), N('SrcComponent', s_=src), N('SrcTerminal', v=str(st))]
    if pts: c.append(N('Points', v=f'[{pts}]'))
    def fin(d): return ([N('Points', v=f'[{d[2]}]')] if len(d) > 2 else []) + [N('DstComponent', s_=d[0]), N('DstTerminal', v=str(d[1]))]
    c += fin(dst[0]) if len(dst) == 1 else [N('Branch', c=fin(d)) for d in dst]
    return N('Connection', c=c)
def quita(s, *nom):                                       # bloques y los cables que salen de ellos
    s.c = [q for q in s.c if not (q.c is not None and ((q.k == 'Component' and attr(q, 'Name') in nom) or (q.k == 'Connection' and attr(q, 'SrcComponent') in nom)))]
def pon(s, *b): s.c += b
def mascara(c, params, init, desc, dibujo):
    fijo = [N('MaskType', s_=q_(desc[0])), N('MaskDescription', s_=q_(desc[1])), N('MaskDisplay', s_=q_(dibujo)), N('MaskDisplayLang', s_='2'), N('MaskIconFrame', v='on'), N('MaskIconOpaque', v='off'), N('MaskIconRotates', v='on')]
    if init: fijo.append(N('MaskInit', s_=q_(init)))
    pp = [N('Parameter', c=[N('Variable', s_=v), N('Prompt', s_=q_(t)), N('Type', v='FreeText'), N('Value', s_=val), N('Show', v='off'), N('Tunable', v='off'), N('TabName', s_=tab)]) for v, t, val, tab in params]
    base = [q for q in c.c if q.c is None and not q.k.startswith('Mask')]; resto = [q for q in c.c if q.c is not None and q.k != 'Parameter']
    c.c = base + fijo + pp + resto
def term(tipo, x, y, d): return N('Terminal', c=[N('Type', v=tipo), N('Position', v=f'[{x}, {y}]'), N('Direction', v=d)])
def puerto(tipo, n, i, x, y, d='right', fl='off', show='on'): return bloque(tipo, n, x, y, d, fl, show, Index=i, Width=-1)
def subsistema(nombre, x, y, frame, ts, partes, show='on'):
    c = bloque('Subsystem', nombre, x, y, 'up', show=show, frame=frame)
    c.c += [N('SampleTime', s_='-1'), N('CodeGenDiscretizationMethod', s_='2'), N('CodeGenTarget', s_='Generic')] + ts
    c.c.append(N('Schematic', c=[N('Location', v='[100, 100; 1300, 700]'), N('ZoomFactor', v='1'), N('SliderPosition', v='[0, 0]'), N('ShowBrowser', v='off'), N('BrowserWidth', v='100')] + partes))
    return c

# =============================== 1. CONTROL DEL IC: filtros en z y PLL discreto
VIEJO = get(T, 'IC 1 + MR 1'); U = sch(VIEJO); C = sch(get(U, 'Control IC')); I = sch(get(U, 'IC'))
def filtro(h, n, x, num, den, w):
    c = get(h, n); y = nums(attr(c, 'Position'))[1]
    setattr_(c, 'Type', 'DiscreteTransferFunction'); setattr_(c, 'Position', f'[{x}, {y:g}]'); setattr_(c, 'Frame', f'[-{w}, -20; {w}, 20]')
    setparam(c, 'Numerator', num); setparam(c, 'Denominator', den)
    ts = clon(pnode(get(C, 'Resonante'), 'Ts')); c.c.insert(c.c.index(pnode(c, 'Denominator')) + 1, ts)
LPF, NOT = ('[1-p_c]', '[1 -p_c]', 32), ('[g_N -2*g_N*c_N g_N]', '[1 -2*g_N*c_N 2*g_N-1]', 76)
filtro(C, 'APF', 220, '[-a_e 1]', '[1 -a_e]', 40)
for q in 'PQ': filtro(C, f'LPF {q}', 468, *LPF); filtro(C, f'Notch {q}', 592, *NOT)
filtro(I, 'LPF P_DC', 895, *LPF); filtro(I, 'Notch P_DC', 1015, *NOT)

suma = lambda n, x, y, s, **k: bloque('Sum', n, x, y, IconShape=1, Inputs=s, DataType=10, DataTypeOverflowMode=1, **k)
prod = lambda n, x, y, s='**', **k: bloque('Product', n, x, y, IconShape=1, Inputs=s, DataType=11, DataTypeOverflowMode=1, **k)
gan = lambda n, x, y, K, **k: bloque('Gain', n, x, y, K=K, Multiplication=1, OutputDataType=10, DataTypeOverflowMode=1, GainDataType=11, **k)
def integ(n, x, y, x0, met, wrap=None):
    return bloque('DiscreteIntegrator', n, x, y, show='on', ExternalReset=1, InitialConditionSource=1, x0=x0, ShowStatePort=1, EnableWrapping=2 if wrap else 1, UpperLimit=wrap or 'inf', LowerLimit='0' if wrap else '-inf', IntegrationMethod=met, SampleTime='Ts')
tag = lambda t, x, y, k='From', n=None, d='right': bloque(k, n or f"{k[0]}_{t}", x, y, d, Tag=t, Visibility=2, NoMatchingCounterpartAction=1 if k == 'From' else 2, CustomMessage='', HighlightLevel=0)
trig = lambda n, x, y, o: bloque('Trigonometry', n, x, y, Operator=o, Unit=1)
nota = lambda x, y, t: N('Annotation', c=[N('Name', s_=q_(f'<html><body><p><span style=" font-size:10pt; font-weight:600;">{t}</span></p></body></html>')), N('Position', v=f'[{x}, {y}]')])
PLL = [
    puerto('Input', 'v', 1, 40, 105), puerto('Output', 'theta', 2, 1100, 405), puerto('Output', 'V_pk', 3, 860, 235), puerto('Output', 'w', 4, 860, 500),
    # SOGI
    suma('e_v', 120, 110, '+-'), gan('k_s', 180, 110, 'k_s', show='on'), suma('k e - v_b', 250, 115, '+-'), prod('x w (a)', 320, 120), integ('v_alfa', 410, 120, '0', 1),
    prod('x w (b)', 560, 125), integ('v_beta', 660, 125, '-Vg_pk', 3), tag('w1', 250, 200, n='F_w1a'), tag('w1', 500, 175, n='F_w1b'),
    tag('va', 520, 60, 'Goto'), tag('vb', 790, 125, 'Goto'),
    # amplitud
    tag('va', 440, 215, n='F_va1'), tag('vb', 440, 255, n='F_vb1'), prod('va^2', 520, 215), prod('vb^2', 520, 255), suma('+', 600, 235, '++'), bloque('Math', 'raiz', 670, 235, Operator=2),
    bloque('Saturation', '|V| min', 740, 235, UpperLimit='inf', LowerLimit='1'), tag('Vm', 790, 285, 'Goto'),
    # detector de fase, PI y angulo
    tag('va', 60, 390, n='F_va2'), tag('vb', 60, 450, n='F_vb2'), tag('th', 60, 420, n='F_th'), trig('cos', 130, 350, 2), trig('sin', 130, 490, 1),
    prod('va cos', 220, 385), prod('vb sin', 220, 455), suma('v_d', 300, 420, '++'), tag('Vm', 300, 480, n='F_Vm'), prod('v_d norm', 380, 425, '*/'),
    gan('Kp', 480, 385, 'Kp_pll', show='on'), gan('Ki', 480, 460, 'Ki_pll', show='on'), integ('int_w', 570, 460, 'w_e', 1), suma('w', 660, 420, '++'), bloque('Saturation', 'w min', 730, 420, UpperLimit='inf', LowerLimit='0.4*w_e'),
    integ('theta_i', 920, 420, '0', 1, '2*pi'), bloque('Delay', 'z^-1', 860, 560, N='1', X0='w_e', Ts='Ts'), tag('w1', 940, 560, 'Goto'), tag('th', 1040, 470, 'Goto'),
    cable('v', 1, ('e_v', 2)), cable('e_v', 1, ('k_s', 1)), cable('k_s', 2, ('k e - v_b', 2)), cable('k e - v_b', 1, ('x w (a)', 2)), cable('F_w1a', 1, ('x w (a)', 3, '290, 200; 290, 125')),
    cable('x w (a)', 1, ('v_alfa', 1)),
    cable('v_alfa', 2, ('x w (b)', 2), ('G_va', 1, '470, 60'), ('e_v', 3, '470, 30; 90, 30; 90, 115'), pts='470, 120'),
    cable('F_w1b', 1, ('x w (b)', 3, '530, 175; 530, 130')), cable('x w (b)', 1, ('v_beta', 1)),
    cable('v_beta', 2, ('G_vb', 1), ('k e - v_b', 3, '730, 165; 215, 165; 215, 120'), pts='730, 125'),
    cable('F_va1', 1, ('va^2', 2, '480, 210'), ('va^2', 3, '480, 220'), pts='480, 215'), cable('F_vb1', 1, ('vb^2', 2, '480, 250'), ('vb^2', 3, '480, 260'), pts='480, 255'),
    cable('va^2', 1, ('+', 2, '560, 215; 560, 230')), cable('vb^2', 1, ('+', 3, '560, 255; 560, 240')), cable('+', 1, ('raiz', 2)), cable('raiz', 1, ('|V| min', 1)),
    cable('|V| min', 2, ('V_pk', 1), ('G_Vm', 1, '770, 285'), pts='770, 235'),
    cable('F_th', 1, ('cos', 1, '95, 350'), ('sin', 1, '95, 490'), pts='95, 420'), cable('F_va2', 1, ('va cos', 3)), cable('F_vb2', 1, ('vb sin', 2)),
    cable('cos', 2, ('va cos', 2, '180, 350; 180, 380')), cable('sin', 2, ('vb sin', 3, '180, 490; 180, 460')),
    cable('va cos', 1, ('v_d', 2, '260, 385; 260, 415')), cable('vb sin', 1, ('v_d', 3, '260, 455; 260, 425')), cable('v_d', 1, ('v_d norm', 2)), cable('F_Vm', 1, ('v_d norm', 3, '340, 480; 340, 430')),
    cable('v_d norm', 1, ('Kp', 1, '430, 385'), ('Ki', 1, '430, 460'), pts='430, 425'), cable('Ki', 2, ('int_w', 1)), cable('Kp', 2, ('w', 2, '620, 385; 620, 415')), cable('int_w', 2, ('w', 3, '620, 460; 620, 425')),
    cable('w', 1, ('w min', 1)), cable('w min', 2, ('theta_i', 1), ('w_sal', 1, '790, 500'), ('z^-1', 1, '790, 560'), pts='790, 420'),
    cable('z^-1', 2, ('G_w1', 1)), cable('theta_i', 2, ('theta', 1, '1000, 405'), ('G_th', 1, '1000, 470'), pts='1000, 420'),
    nota(380, 15, 'SOGI'), nota(620, 190, 'Amplitud'), nota(300, 335, 'Detector de fase'), nota(570, 350, 'PI'), nota(920, 380, '&Aacute;ngulo'),
]
for b in PLL:
    if b.k == 'Component' and attr(b, 'Type') == 'Output' and attr(b, 'Name') == 'w': setattr_(b, 'Name', 'w_sal', True)
viejo = get(C, 'PLL'); pos = nums(attr(viejo, 'Position'))
pll = subsistema('PLL', *[int(v) for v in pos], '[-40, -20; 40, 20]', [term('Input', -40, 0, 'left'), term('Output', 44, -10, 'right'), term('Output', 44, 0, 'right'), term('Output', 44, 10, 'right')], PLL)
mascara(pll, [], '', ('PLL 1F discreto', 'PLL monofasico SOGI en tiempo discreto (Ts). Mismas ganancias que el Single-Phase PLL de PLECS, ajuste Basic.'),
        "Icon:text(-4, -6, 'PLL (z)')\nIcon:text(-4, 8, '1', 'FontSize', 10)\nIcon:line({36, 30, 35}, {-8, -8, -12})\nIcon:line({36, 36}, {-3, 3})\nIcon:circle(33, 0, 0.5)\nIcon:line({30, 30}, {-3, 3})\nIcon:text(33, 10, 'w')")
C.c[C.c.index(viejo)] = pll

# =============================== 2. BLOQUE "IC": control + potencia, con puertos DC y parametros propios
quita(U, 'Micro-red', 'Reloj Q', 'Perfil Q_IC(t)', 'P_IC*')
U.c = [w for w in U.c if not (w.c is not None and w.k == 'Connection' and attr(w, 'SrcComponent') == 'IC' and attr(w, 'SrcTerminal') == '4')]
zoh = lambda n, x, y, d='right', **k: bloque('ZeroOrderHold', n, x, y, d, Ts='Ts', **k)
pon(U, puerto('Input', 'P*', 1, 50, 80), puerto('Input', 'Q*', 2, 50, 150), puerto('Port', 'DC+', 5, 230, 420, 'left', show='on'), puerto('Port', 'DC-', 6, 230, 460, 'left', show='on'),
    zoh('Muestreo P*', 100, 80), zoh('Muestreo Q*', 100, 150), zoh('Muestreo v_g, i_ac', 400, 295, 'up', show='on', lab='east'),
    cable('P*', 1, ('Muestreo P*', 1)), cable('Muestreo P*', 2, ('Control IC', 1, '370, 80'), ('G_u_Pref', 1, '140, 40'), pts='140, 80'),
    cable('Q*', 1, ('Muestreo Q*', 1)), cable('Muestreo Q*', 2, ('Control IC', 4, '230, 100; 330, 100'), ('G_u_Qref', 1, '230, 190'), pts='230, 150'),
    cable('IC', 4, ('Muestreo v_g, i_ac', 1)), cable('Muestreo v_g, i_ac', 2, ('Control IC', 2)),
    cable('DC+', 1, ('IC', 1), tipo='Wire'), cable('DC-', 1, ('IC', 2), tipo='Wire'))
for n, i in (('L', 3), ('N', 4), ('med', 7)): setparam(get(U, n), 'Index', str(i))
setattr_(get(U, 'IC'), 'Name', 'Potencia', True); setattr_(get(U, 'Scope IC + MR'), 'Name', 'Scope del IC', True)
def renombra(n, a, b):
    for q in n.c:
        if q.c is not None: renombra(q, a, b)
        elif q.k in ('SrcComponent', 'DstComponent') and q.val() == a: q.s = b
for w in conns(U): renombra(w, 'IC', 'Potencia'); renombra(w, 'Scope IC + MR', 'Scope del IC')
ICB = VIEJO; setattr_(ICB, 'Name', 'IC 1', True); setattr_(ICB, 'Show', 'on'); setattr_(ICB, 'Frame', '[-70, -45; 70, 45]'); setattr_(ICB, 'LabelPosition', 'west')
ICB.c = [q for q in ICB.c if q.k not in ('Terminal', 'TerminalNames')]
ICB.c[-1:-1] = [term('Input', -35, -45, 'up'), term('Input', -15, -45, 'up'), term('Port', -45, 45, 'down'), term('Port', -25, 45, 'down'), term('Port', 70, -30, 'right'), term('Port', 70, 10, 'right'), term('Output', 70, 30, 'right')]
assert ICB.c[-1].k == 'Schematic'
INIT = '''% Todo sale de los parametros del dialogo: la copia no depende de variables del modelo.
w_e = 2*pi*f_g;  Vg_pk = sqrt(2)*Vg_rms;  Vdc_min = 50;
% (1) APF(z) = (1 - a_e z)/(z - a_e): ganancia 1 y -90 grados exactos a f_g
a_e = (1 - tan(w_e*Ts/2))/(1 + tan(w_e*Ts/2));
% (2) LPF(z) = (1 - p_c)/(z - p_c);  Notch(z) = g_N (z^2 - 2 c_N z + 1)/(z^2 - 2 g_N c_N z + 2 g_N - 1)
w_c = 2*pi*f_c;  p_c = exp(-w_c*Ts);
w_N = 2*w_e;  c_N = cos(w_N*Ts);  g_N = 1/(1 + tan(z_N*w_N*Ts));
% (3) PI de potencia: P = V^ Id/2
I_max = sqrt(2)*S_IC/Vg_rms;  Id_max = 0.9*I_max;  Iq_max = sqrt(I_max^2 - Id_max^2);
Kp_P = 2/Vg_pk;  Ki_P = Kp_P*w_c;  Kbc_P = Ki_P/Kp_P;
% (4) PLL SOGI: Kp = 9.2/t_s, Ki = Kp^2/2 (amortiguamiento 0.707)
k_s = sqrt(2);  Kp_pll = 9.2/t_s;  Ki_pll = Kp_pll^2/2;
% (6) Resonante
c_e = cos(w_e*Ts);  k_R = L_f*2*pi*f_bw;
'''
E_, K_ = 'Equipo', 'Control'
PAR = [('S_IC', 'Potencia aparente S [VA]', '6000', E_), ('Vg_rms', 'Tensión fase-neutro [V rms]', '220', E_), ('f_g', 'Frecuencia de la red [Hz]', '50', E_), ('L_f', 'Inductancia del filtro L_f [H]', '4e-3', E_), ('R_f', 'Resistencia del filtro R_f [Ohm]', '0.10', E_), ('V_lim', 'Tope de |v_inv*|, bajo el menor V_dc [V]', '380', E_),
       ('Ts', 'Período de muestreo T_s [s]', '1/15000', K_), ('f_c', 'Corte del pasa-bajos de P y Q [Hz]', '5', K_), ('z_N', 'Amortiguamiento del Notch', '0.5', K_), ('t_s', 'Asentamiento del PLL [s]', '0.06', K_), ('f_bw', 'Ancho de banda del lazo de corriente [Hz]', '800', K_), ('r_R', 'Radio de los ceros del resonante (< 1)', '0.996', K_)]
rgb = lambda c, o: '{light = {%s}, dark = {%s}}' % (c, o)
DIB = f"""Icon:color({rgb('227, 238, 250', '20, 46, 84')})
Icon:patch({{-34, 34, 34, -34, -34}}, {{-16, -16, 20, 20, -16}})
Icon:color({rgb('31, 95, 175', '120, 178, 245')})
Icon:line({{-34, 34, 34, -34, -34}}, {{-16, -16, 20, 20, -16}})
Icon:line({{-34, 34}}, {{20, -16}})
Icon:line({{-28, -24, -20, -16, -12}}, {{-6, -10, -6, -2, -6}})
Icon:line({{12, 28}}, {{8, 8}})
Icon:line({{12, 28}}, {{12, 12}})
Icon:text(-35, -36, 'P*', 'FontSize', 8)
Icon:text(-13, -36, 'Q*', 'FontSize', 8)
Icon:text(-45, 36, 'L', 'FontSize', 8)
Icon:text(-25, 36, 'N', 'FontSize', 8)
Icon:text(56, -30, 'DC+', 'FontSize', 8)
Icon:text(56, 10, 'DC-', 'FontSize', 8)
Icon:text(56, 30, 'med', 'FontSize', 8)"""
mascara(ICB, PAR, INIT, ('IC monofásico con control', 'Inversor monofásico promedio + filtro L + control discreto de P y Q. Copiar y pegar: L a la fase, N al neutro, DC+ y DC- a la micro-red (que debe incluir su condensador de bus). P* y Q* > 0: el IC entrega a la red. med = [P, Q, V_dc, P_DC].'), DIB)

# =============================== 3. MICRO-RED: bloque aparte, enchufado a DC+ / DC-
MRS = leer(sys.argv[1])[0]; MR = clon(get(sch(get(sch(MRS), 'IC 1 + MR 1')), 'Micro-red'))
setattr_(MR, 'Name', 'Micro-red 1', True); setattr_(MR, 'Position', '[1040, 245]'); setattr_(MR, 'Show', 'on')
for t, y in zip(terms(MR), (-20, 20)): setattr_(t, 'Position', f'[-60, {y}]'); setattr_(t, 'Direction', 'left')
dib = attr(MR, 'MaskDisplay').replace('\\n', '\n')
dib = re.sub(r'Icon:line\(\{([^}]*)\}', lambda m: 'Icon:line({' + ', '.join(f'{-float(v):g}' for v in m[1].split(',')) + '}', dib); dib = re.sub(r'Icon:text\((-?\d+)', lambda m: f'Icon:text({-int(m[1])}', dib)
mascara(MR, [('V_th', 'Tensión en vacío V_th [V]', 'V_th', 'Micro-red'), ('R_th', 'Resistencia de droop R_th [Ohm]', 'R_th', 'Micro-red'), ('C_bus', 'Condensador del bus C_bus [F]', 'C_bus', 'Micro-red')], '',
        ('Micro-red DC (Thévenin)', 'Micro-red vista desde el IC: fuente V_th tras la resistencia de droop, más el condensador del bus. Se puede reemplazar por otro modelo con terminales DC+ y DC-.'), dib)

# =============================== 4. HOJA PRINCIPAL
CO = get(T, 'Consigna P_IC 1'); setattr_(CO, 'Name', 'Consigna IC 1', True); H = sch(CO)
H.c = [q for q in H.c if q.k not in ('Component', 'Connection', 'Annotation')]
look = lambda n, x, y, a, b: bloque('Lookup1D', n, x, y, show='on', mas=(('x', a), ('f(x)', b), ('ZeroCrossingSignals', 2)))
pon(H, bloque('Clock', 'Reloj', 60, 100), look('Perfil P*', 170, 100, 't_ic1', 'P_IC1'), look('Perfil Q*', 170, 170, 't_q1', 'Q_IC1'), puerto('Output', 'P*', 1, 270, 100), puerto('Output', 'Q*', 2, 270, 170),
    cable('Reloj', 1, ('Perfil P*', 1), ('Perfil Q*', 1, '110, 170'), pts='110, 100'), cable('Perfil P*', 2, ('P*', 1)), cable('Perfil Q*', 2, ('Q*', 1)))
CO.c = [q for q in CO.c if q.k not in ('Terminal', 'TerminalNames')]; CO.c.insert(-1, term('Output', 0, 25, 'down')); CO.c.insert(-1, term('Output', 20, 25, 'down'))
assert CO.c[-1].k == 'Schematic'
G = get(T, 'G_Pref'); setattr_(G, 'Position', '[755, 175]'); setattr_(G, 'Direction', 'left')
T.c = [w for w in T.c if not (w.c is not None and w.k == 'Connection' and attr(w, 'SrcComponent') in ('IC 1 + MR 1', 'Consigna P_IC 1'))]
def rn(n):
    for q in n.c:
        if q.c is not None: rn(q)
        elif q.k == 'DstComponent' and q.val() == 'IC 1 + MR 1': q.s = 'IC 1'; t = next(z for z in n.c if z.k == 'DstTerminal'); t.v = {'2': '3', '3': '4'}[t.val()]
for w in conns(T): rn(w)
pon(T, MR, cable('Consigna IC 1', 1, ('IC 1', 1), ('G_Pref', 1), pts='785, 175'), cable('Consigna IC 1', 2, ('IC 1', 2)), cable('IC 1', 7, ('G_IC1_med', 1)),
    cable('IC 1', 5, ('Micro-red 1', 1), tipo='Wire'), cable('IC 1', 6, ('Micro-red 1', 2), tipo='Wire'))

# =============================== 5. MEDICIONES: promedio de un ciclo con muestras
for c in comps(sch(get(T, 'Mediciones'))):
    if attr(c, 'Type') == 'PeriodicAverage':
        setattr_(c, 'Type', 'DiscreteMean'); c.c = [q for q in c.c if q.k != 'Parameter'] + [N('Parameter', c=[N('Variable', s_=k), N('Value', s_=v), N('Show', v='off')]) for k, v in (('x0', '0'), ('ts', 'Ts'), ('ns', 'N_m'))]
for w in conns(sch(get(T, 'Mediciones'))):                # Periodic Average: salida 1, entrada 2.  Discrete Mean: entrada 1, salida 2
    def cam(n):
        for a in ('Src', 'Dst'):
            nm = attr(n, a + 'Component')
            if nm and nm.startswith('prom. 1 ciclo'): t = next(z for z in n.c if z.k == a + 'Terminal'); t.v = MAPA[t.val()]
        for b in n.c:
            if b.k == 'Branch' and b.c is not None: cam(b)
    MAPA = {'1': '2', '2': '1'}; cam(w)

# =============================== 6. SOLVER Y PARAMETROS GLOBALES
for k, v in (('CircuitModel', 'DiscStateSpace'), ('Solver', 'FixedStepDiscrete'), ('FixedStep', 'Ts_sim')): setattr_(P, k, v, True)
ini = next(n for n in P.c if n.c is None and n.k == 'InitializationCommands')
t = ini.s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
def cambia(a, b, s):
    global t
    i0 = t.index(a); j = t.index(b, i0); t = t[:i0] + s + t[j:]
cambia('Ts   = 1/15000;', 'V0   =', '''Ts     = 1/15000;     % muestreo del control y de las mediciones [s]
Ts_sim = Ts/5;        % paso fijo de la simulacion [s] (Ts debe ser multiplo entero)
N_m    = round(1/(50*Ts));   % muestras por ciclo de red para promedios y rms
''')
cambia('%% ---------- 3. IC', '%% Consigna de potencia', '''%% ---------- 3. RED Y CONSIGNAS -----------------------------------------
%% El IC y su control se ajustan en el dialogo del bloque IC (doble clic); aqui no hay parametros suyos.
f_g   = 50;                 % frecuencia de la red [Hz]
Vg_rms = 220;               % tension fase-neutro [V rms]
Vg_pk = sqrt(2)*Vg_rms;     % amplitud [V]
w_g   = 2*pi*f_g;           % [rad/s]
R_f   = 0.10;               % solo para la V_dc calculada (seccion 7): igual al R_f del bloque IC [Ohm]
''')
t = t.replace('%%  Control del IC: APF + PLL + P y Q + PI + resonante, en un solo subsistema. P* = P_IC (> 0 entrega).', '%%  Simulacion en tiempo discreto: paso fijo Ts_sim; control y mediciones a Ts.')
ini.s = q_(t)
def ordena(n):
    for q in n.c:
        if q.c is not None: ordena(q)
    if n.k == 'Schematic':
        o = {'Component': 1, 'Connection': 2}; n.c = sorted(n.c, key=lambda q: o.get(q.k, 3) if q.c is not None else 0)
def guarda(f): setattr_(P, 'Name', os.path.basename(f)[:-6], True); ordena(P); escribir(ARB, f); print('Escrito', f)
setattr_(CO, 'MaskDisplay', attr(CO, 'MaskDisplay').replace("text(32, 6, 'P*')", "text(20, 2, 'P*, Q*')"), True)
guarda(sys.argv[2])

# =============================== 7. PRUEBA DE COPIA: el mismo bloque en las fases a, b y c
def corre(n, dx):                                         # desplaza en x bloques y cables del panel derecho
    for q in n.c:
        if q.c is not None: corre(q, dx)
        elif q.k in ('Position', 'Points') and q.val(): v = nums(q.val()); q.v = '[' + '; '.join(f'{a + dx:g}, {b:g}' for a, b in zip(v[::2], v[1::2])) + ']'
der = {attr(c, 'Name') for c in comps(T) if nums(attr(c, 'Position'))[0] >= 1600}
for q in T.c:
    if q.c is None: continue
    if q.k == 'Component' and attr(q, 'Name') in der:
        p = next(z for z in q.c if z.k == 'Position'); v = nums(p.val()); p.v = f'[{v[0] + 350:g}, {v[1]:g}]'
    if q.k == 'Connection' and attr(q, 'SrcComponent') in der: corre(q, 350)
def copia(n, dx, mr):
    a, m, k = clon(get(T, 'IC 1')), clon(get(T, 'Micro-red 1')), clon(get(T, 'Consigna IC 1'))
    for b, nm in ((a, f'IC {n}'), (m, f'Micro-red {n}'), (k, f'Consigna IC {n}')):
        setattr_(b, 'Name', nm, True); v = nums(attr(b, 'Position')); setattr_(b, 'Position', f'[{v[0] + dx:g}, {v[1]:g}]')
    setparam(get(sch(k), 'Perfil P*'), 'f(x)', f'P_IC{n}'); setparam(get(sch(k), 'Perfil Q*'), 'f(x)', f'Q_IC{n}')
    for v_, x in zip(('V_th', 'R_th', 'C_bus'), mr): setparam(m, v_, x)
    pon(T, a, m, k, cable(f'Consigna IC {n}', 1, (f'IC {n}', 1)), cable(f'Consigna IC {n}', 2, (f'IC {n}', 2)), cable(f'IC {n}', 5, (f'Micro-red {n}', 1), tipo='Wire'), cable(f'IC {n}', 6, (f'Micro-red {n}', 2), tipo='Wire'))
copia(2, 380, ('400', '1.6', '2.2e-3')); copia(3, 760, ('390', '0.5', '3.3e-3'))
W = lambda src, st, *d, pts=None: cable(src, st, *d, tipo='Wire', pts=pts)
B = lambda pts, *h: N('Branch', c=[N('Points', v=f'[{pts}]')] + list(h))
D = lambda n, k, pts=None: N('Branch', c=([N('Points', v=f'[{pts}]')] if pts else []) + [N('DstComponent', s_=n), N('DstTerminal', v=str(k))])
T.c = [w for w in T.c if not (w.c is not None and w.k == 'Connection' and attr(w, 'SrcComponent') in ('Carga b', 'Carga c', 'L2n'))]
def W2(src, st, pts, *ram): return N('Connection', c=[N('Type', v='Wire'), N('SrcComponent', s_=src), N('SrcTerminal', v=str(st)), N('Points', v=f'[{pts}]')] + list(ram))
pon(T, W2('L2b', 2, '1155, 460', D('IC 2', 3), B('1200, 460', D('Carga b', 1), D('vbn', 1, '1260, 460'))),
    W2('L2c', 2, '1080, 520', D('Carga c', 1), B('1110, 520', D('vcn', 1, '1140, 520'), D('IC 3', 3, '1110, 350; 1535, 350'))),
    W2('L2n', 2, '830, 600', D('IC 1', 4, '830, 325; 795, 325'), B('1080, 600', D('Carga c', 2), B('1140, 600', D('vcn', 2), B('1175, 600', D('IC 2', 4), B('1200, 600', D('Carga b', 2), B('1260, 600', D('vbn', 2), B('1320, 600', D('Carga a', 2), B('1380, 600', D('van', 2), B('1460, 600', D('vn', 1), D('IC 3', 4, '1555, 600')))))))))))
t = ini.s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
cambia('t_q1  =', '%% ---------- 4', '''t_q1  = [0 1.7 1.7001 1e6];
Q_IC1 = [0 0 2000 2000];  Q_IC2 = [0 0 0 0];  Q_IC3 = [0 0 0 0];   % [var] (> 0: el IC entrega reactiva inductiva)

''')
cambia('%% ---------- 6.', 'Tsim  =', '''%% ---------- 6. ENSAYO: TRES IC, UNO POR FASE ------------------------
%%  0   - 0.4 s : los tres en 0        (desbalance base; los PLL enganchan)
%%  0.4 - 0.9 s : +1233, -267, -967 W  (cada fase queda en el promedio: I_n baja a casi 0)
%%  0.9 - 1.4 s : cambia SOLO el IC 2  (los otros dos no deben moverse)
%%  1.4 - 2.0 s : 5000, 3000, -2000 W  (y en 1.7 s, Q = 2000 var solo en el IC 1)
''')
cambia('P_IC1 =', '%% ---------- 7', '''P_IC1 = [0 0 1233 1233  1233  1233  5000  5000];   % [W] IC 1, fase a
P_IC2 = [0 0 -267 -267  1500  1500  3000  3000];   % [W] IC 2, fase b
P_IC3 = [0 0 -967 -967  -967  -967 -2000 -2000];   % [W] IC 3, fase c
''')
for a, b in (('%% G_a depende de |V_an|', '%% G_k depende de |V_kn|'), ('de la fase a: G_a = 1/R_nog_a - P_IC/|V_an|^2', 'de su fase: G_k = 1/R_nog_k - P_ICk/|V_kn|^2'), ('Van_it = Vg_rms;', 'V_it = Vg_rms*[1 1 1];'),
             ('G = [1/R_nog_a - P_IC1(m)/Van_it^2, 1/R_nog_b, 1/R_nog_c];', 'G = [1/R_nog_a 1/R_nog_b 1/R_nog_c] - [P_IC1(m) P_IC2(m) P_IC3(m)]./V_it.^2;'), ('Van_it = sqrt(Vr(1)^2 + Vi(1)^2);', 'V_it = sqrt(Vr.^2 + Vi.^2);'), ('CON UN IC CONECTADO ENTRE LA FASE a Y EL NEUTRO', 'CON TRES IC, UNO POR FASE (prueba de copiar y pegar)')):
    assert t.count(a) >= 1, a; t = t.replace(a, b)
ini.s = q_(t); guarda(sys.argv[3])
