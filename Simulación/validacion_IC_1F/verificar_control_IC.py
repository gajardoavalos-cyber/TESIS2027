#!/usr/bin/env python
"""Simula el control TAL COMO ESTA CABLEADO en el .plecs, sin abrir PLECS.

Lee los bloques y las conexiones del subsistema 'Control IC', los evalua cada Ts y los une a la red
(alimentador 4 hilos + filtro del IC + bus DC) resuelta en forma exacta entre muestras.
Uso: python verificar_control_IC.py modelo.plecs [datos.npz] [f_red=49.5] [L_real=0.003] [P_final=8000]
"""
import sys, re, math
import numpy as np
from scipy.linalg import expm
from plecs_io import *

P = leer(sys.argv[1])[0]; U = sch(get(sch(P), 'IC 1 + MR 1')); S = sch(get(U, 'Control IC'))
# ---- parametros: se ejecuta el init (Octave simple) traducido a Python
V = dict(pi=math.pi, sqrt=np.sqrt, tan=math.tan, cos=np.cos, sin=np.sin, inf=math.inf)
txt = attr(P, 'InitializationCommands').replace('\\n', '\n').replace('\\\\', '\\').split('%% ---------- 7.')[0]
def ev(e):
    e = e.replace('^', '**').strip()
    if e.startswith('[') : e = '[' + ','.join(re.split(r'[,\s]+(?![^(]*\))', e[1:e.index(']')].strip(' ,'))) + ']' + e[e.index(']')+1:]
    e = re.sub(r'\[', 'np.array([', e); e = re.sub(r'\]', '],float)', e)
    return eval(e, {'np': np}, V)
for l in txt.split('\n'):
    for q in re.sub(r'%.*', '', l).split(';'):
        m = re.match(r'\s*(\w+)\s*=\s*(.+)', q)
        if m:
            e = m[2]; pre = re.match(r'(\w+)\*\[', e)
            V[m[1]] = V[pre[1]] * ev(e[e.index('['):]) if pre else ev(e)
args = [a for a in sys.argv[2:] if '=' not in a]; cam = [a.split('=') for a in sys.argv[2:] if '=' in a]
# cambios de PLANTA (no del control), p. ej. f_red=49.5 L_real=0.003 ruido=1
planta = {'f_red': V['f_g'], 'L_real': V['L_f'], 'K_c': 1.0, **{a: float(b) for a, b in cam}}
V['w_g'] = 2*math.pi*planta['f_red']; V['L_f'] = planta['L_real']
V['Kp_P'] *= planta.pop('esc_Kp', 1.0); V['Ki_P'] *= planta.pop('esc_Ki', 1.0)      # para ver el efecto de cada ganancia
if 'P_final' in planta: V['P_IC1'][-2:] = planta['P_final']
R_c = planta['K_c']   # factor sobre las cargas
# ---- netlist: entrada (bloque, terminal) <- salida (bloque, terminal)
C = {attr(c, 'Name'): c for c in comps(S)}; src = {}
def ramas(n, o):
    if attr(n, 'DstComponent') is not None: src[attr(n, 'DstComponent'), int(attr(n, 'DstTerminal'))] = o
    for b in n.c:
        if b.k == 'Branch' and b.c is not None: ramas(b, o)
for w in conns(S): ramas(w, (attr(w, 'SrcComponent'), int(attr(w, 'SrcTerminal'))))
tag = {param(c, 'Tag'): n for n, c in C.items() if attr(c, 'Type') == 'Goto'}
Ts = V['Ts']; idx = {int(param(c, 'Index')): n for n, c in C.items() if attr(c, 'Type') in ('Input', 'Output')}
# ---- bloque de libreria Single-Phase PLL, tipo SOGI, ajuste Basic (ecuaciones leidas de components.plecs, PLECS 5.0)
PLLS = {}
class PLL:
    def __init__(s, c):
        g = lambda k: float(ev(param(c, k)))
        assert (g('type'), g('units'), g('contr_design')) == (2, 1, 1), 'solo esta previsto SOGI, rad/s, Basic'
        f0 = g('f0')/2/math.pi; s.w0 = g('f0'); s.Kp = 9.2/(3/f0); s.Ki = s.Kp/((3/f0)*0.5/2.3); s.k = math.sqrt(2)
        s.x = [0.0, -g('Vpk'), g('theta0'), s.w0]; s.v = None         # v_alfa, v_beta, theta, integral del PI
    def f(s, x, v):
        a, b, th, z = x; d = (a*math.cos(th) + b*math.sin(th))/max(math.hypot(a, b), 1e-4); w = max(z + s.Kp*d, 0.4*s.w0)
        return (w*(s.k*(v - a) - b), w*a, w, s.Ki*d), w
    def __call__(s, v):                                               # avanza de la muestra anterior a esta (RK4, v lineal)
        if s.v is not None:
            y = s.x; m = (v + s.v)/2; av = lambda k, h: [p + h*q for p, q in zip(y, k)]
            k1 = s.f(y, s.v)[0]; k2 = s.f(av(k1, Ts/2), m)[0]; k3 = s.f(av(k2, Ts/2), m)[0]; k4 = s.f(av(k3, Ts), v)[0]
            s.x = [p + Ts/6*(a + 2*b + 2*c + d) for p, a, b, c, d in zip(y, k1, k2, k3, k4)]; s.x[2] %= 2*math.pi
        s.v = v; return s.x[2], math.hypot(s.x[0], s.x[1]), s.f(s.x, v)[1]
# ---- el esquema se traduce UNA vez a codigo Python (mas rapido que recorrerlo en cada muestra)
cod, post, est, var, usados = [], [], [], {}, set()
def estado(v): est.append(float(v)); return f'x[{len(est) - 1}]'
def inp(n, t): return out(*src[n, t])
def out(n, t=1):
    if (n, t) in var:
        assert var[n, t], f'lazo algebraico en {n}'
        return var[n, t]
    var[n, t] = None; c = C[n]; T = attr(c, 'Type'); usados.add(n); o = f'y{len(var)}'
    if T == 'Input': e = f"u{param(c, 'Index')}"
    elif T == 'SignalDemux': e = f'{inp(n, 1)}[{t - 2}]'
    elif T == 'SignalMux': e = '(' + ', '.join(inp(n, i + 2) for i in range(int(param(c, 'Width')))) + ')'
    elif T == 'From': e = inp(tag[param(c, 'Tag')], 1)
    elif T == 'Gain': e = f"{float(prm(c, 'K'))!r}*{inp(n, 1)}"
    elif T == 'Constant': e = repr(float(prm(c, 'Value')))
    elif T in ('Sum', 'Product'):
        e = '0.0' if T == 'Sum' else '1.0'
        for i, s in enumerate(re.findall(r'[-+*/]', param(c, 'Inputs'))): e += f' {s} {inp(n, i + 2)}'
    elif T == 'Math': e = (lambda u: f'{u}*{u}' if param(c, 'Operator') == '1' else f'sqrt({u})')(inp(n, 2))
    elif T == 'Trigonometry': e = f"{'sin' if param(c, 'Operator') == '1' else 'cos'}({inp(n, 1)})"
    elif T == 'Saturation': e = f"min(max({inp(n, 1)}, {float(prm(c, 'LowerLimit'))!r}), {float(prm(c, 'UpperLimit'))!r})"
    elif T == 'DiscreteTransferFunction':
        num, den = prm(c, 'Numerator'), prm(c, 'Denominator'); assert abs(den[0] - 1) < 1e-12
        u = inp(n, 1); z = [estado(0) for _ in den[1:]]; e = f'{float(num[0])!r}*{u} + {z[0]}'
        for i in range(len(z)): post.append(f'{z[i]} = {float(num[i+1])!r}*{u} - ({float(den[i+1])!r})*{o}' + (f' + {z[i+1]}' if i + 1 < len(z) else ''))
    elif T == 'TransferFunction':                                     # continua: exacta para entrada lineal entre muestras
        from scipy.signal import cont2discrete
        num, den, _ = cont2discrete((np.atleast_1d(prm(c, 'Numerator')), np.atleast_1d(prm(c, 'Denominator'))), float(Ts), method='foh'); num = num[0]
        u = inp(n, 1); z = [estado(0) for _ in den[1:]]; e = f'{float(num[0])!r}*{u} + {z[0]}'
        for i in range(len(z)): post.append(f'{z[i]} = {float(num[i+1])!r}*{u} - ({float(den[i+1])!r})*{o}' + (f' + {z[i+1]}' if i + 1 < len(z) else ''))
    elif T == 'Reference' and 'Single-Phase PLL' in attr(c, 'SrcComponent'):
        q = f'pll{len(PLLS)}'; u = inp(n, 1); PLLS[q] = PLL(c); cod.append(f'{o}p = {q}({u})')
        for i in (2, 3, 4): var[n, i] = f'{o}p[{i - 2}]'
        return var[n, t]
    elif T == 'Reference':
        kp, ki, kb = (float(prm(c, q)) for q in ('kp', 'ki', 'kbc')); hi, lo = float(ev(param(c, 'up_limit'))), float(ev(param(c, 'low_limit')))
        er = inp(n, 1); z = estado(0); cod.append(f'{o}s = {kp!r}*{er} + {z}'); e = f'min(max({o}s, {lo!r}), {hi!r})'
        post.append(f'{z} += Ts*({ki!r}*{er}' + (f' + {kb!r}*({o} - {o}s))' if param(c, 'aw_method') == '2' else ')'))
    elif T == 'DiscreteIntegrator':
        z = estado(0); var[n, t] = e = z; cod.append(f'{o} = {z}'); var[n, t] = o      # Euler adelante: sin paso directo
        post.append((n, z)); return o
    else: raise SystemExit(f'bloque no previsto: {T}')
    cod.append(f'{o} = {e}'); var[n, t] = o; return o
prm = lambda c, k: ev(param(c, k))
sal = {i: inp(n, 1) for i, n in idx.items() if attr(C[n], 'Type') == 'Output'}; tg = {k: inp(n, 1) for k, n in tag.items()}
post = [q if isinstance(q, str) else f'{q[1]} += Ts*{inp(q[0], 1)}' for q in post]
fn = 'def paso(u1, u2, u4):\n ' + '\n '.join(cod + post) + f"\n return ({sal[3]}, {sal[5]}, ({', '.join(tg.values())}))"
ns = dict(sin=math.sin, cos=math.cos, sqrt=math.sqrt, inf=math.inf, Ts=float(Ts), x=est, **PLLS); exec(fn, ns); paso = ns['paso']
# ---- red: x = [ia ib ic io cos sin], entrada v_inv constante en Ts
Rl = V['R_lin1'] + V['R_lin2']; Ll = V['L_lin1'] + V['L_lin2']; R = np.array([V['R_nog_a'], V['R_nog_b'], V['R_nog_c']]) / R_c
M = np.zeros((4, 4)); M[:3, :3] = Ll * (np.eye(3) + 1); M[3, 3] = V['L_f']
A = np.zeros((7, 7)); A0 = np.zeros((4, 7)); A0[:3, :3] = -Rl * (np.eye(3) + 1) - np.diag(R); A0[0, 3] = -R[0]
ph = np.array([V['phi_a'], V['phi_b'], V['phi_c']])
A0[:3, 4] = V['Vg_pk'] * np.sin(ph); A0[:3, 5] = V['Vg_pk'] * np.cos(ph)       # v = Vpk sin(wt + phi)
A0[3, 0] = -R[0]; A0[3, 3] = -R[0] - V['R_f']; A0[3, 6] = 1
A[:4] = np.linalg.solve(M, A0); A[4, 5] = -V['w_g']; A[5, 4] = V['w_g']
F = expm(A * Ts); x = np.zeros(7); x[4] = 1; vdc = V['V0']
N_ = int(round(2.0 / Ts)); H = {k: np.zeros(N_) for k in ('t', 'P*', 'Q*', 'P', 'Q', 'Vdc', 'ia', 'ib', 'ic', 'va', 'vinv', *tag)}
for k in range(N_):
    t = k * Ts; va = R[0] * (x[0] + x[3]); io = x[3]
    ps = np.interp(t, V['t_ic1'], V['P_IC1']); qs = np.interp(t, V['t_q1'], V['Q_IC1'])
    v, pq, g = paso(ps, (va, -io), qs)
    for q, z in (('t', t), ('P*', ps), ('Q*', qs), ('P', pq[0]), ('Q', pq[1]), ('Vdc', vdc), ('ia', x[0]), ('ib', x[1]), ('ic', x[2]), ('va', va), ('vinv', v)): H[q][k] = z
    for q, z in zip(tg, g): H[q][k] = z
    x[6] = v; xn = F @ x; im = (io + xn[3]) / 2
    vdc += Ts / V['C_bus'] * ((V['V_th'] - vdc) / V['R_th'] - v * im / vdc); x = xn
for n in C: assert n in usados or attr(C[n], 'Type') in ('Scope', 'Goto', 'Output', 'SignalMux', 'From'), f'bloque suelto: {n}'
print('Kp_P=%.5f Ki_P=%.4f Kbc=%.1f Id_max=%.1f Iq_max=%.1f k_R=%.2f' % tuple(V[q] for q in ('Kp_P','Ki_P','Kbc_P','Id_max','Iq_max','k_R')))
print('tramo        P*     P       Q*     Q       Id     Iq    Vdc   Pa_cab  In_rms  Van_rms  w/2pi  err_i_rms')
n1 = int(round(0.02 / Ts)); W = V['w_g']; T = H['t']
for tf in (0.4, 0.9, 1.4, 1.7, 2.0):
    s = slice(int(round(tf / Ts)) - 5 * n1, int(round(tf / Ts))); m = lambda z: np.mean(z[s])
    e = V['Vg_pk'] * np.sin(W * T); rms = lambda z: math.sqrt(m(z * z))
    print(f"hasta {tf:.1f} {m(H['P*']):7.0f} {m(H['P']):7.1f} {m(H['Q*']):6.0f} {m(H['Q']):7.1f} {m(H['Id']):7.2f} {m(H['Iq']):6.2f} {m(H['Vdc']):6.1f} {m(e*H['ia']):7.0f} {rms(H['ia']+H['ib']+H['ic']):6.2f} {rms(H['va']):7.1f} {m(H['w'])/2/math.pi:8.3f} {rms(H['iref']-H['i_o']):.3f}")
def t2(sig, ref, t0, t1, tol):
    s = (T >= t0) & (T < t1); bad = np.where(abs(sig[s] - ref) > tol)[0]; return (bad[-1] + 1) * Ts * 1e3 if len(bad) else 0
for a, b, r in ((.4, .9, 1850), (.9, 1.4, -3000), (1.4, 1.7, 5000)): print(f'P a {r}: entra al +-2% en {t2(H["P"], r, a, b, 0.02*abs(r)):.0f} ms, max P medida {H["P"][(T>=a)&(T<b)].max():.0f}, min {H["P"][(T>=a)&(T<b)].min():.0f}')
print(f'Q a 2000: {t2(H["Q"], 2000, 1.7001, 2, 40):.0f} ms;  PLL |V^ sin(theta) - v_g| < 1 % desde {t2(H["Vpk"]*np.sin(H["th"]) - H["v_g"], 0, 0, .4, .01*V["Vg_pk"]):.0f} ms;  max |i_o| {abs(H["i_o"]).max():.1f} A;  max |v_inv| {abs(H["vinv"]).max():.0f} V;  Vdc min {H["Vdc"].min():.1f}')
print('En 1.7-2.0 s: max |dP| por el escalon de Q = %.0f W' % abs(H['P'][T >= 1.7] - 5000).max())
if args: np.savez(args[0], **{k: v for k, v in H.items()})
