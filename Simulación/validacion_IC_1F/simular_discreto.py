#!/usr/bin/env python
"""Simula un .plecs de paso fijo SIN abrir PLECS, leyendo todo del archivo: circuito, cables, mascaras y muestreo.
Uso: python simular_discreto.py modelo.plecs salida.npz [sub=N] [retardo=1] [variable=valor ...]
 - Parametros: los evalua el Octave que trae PLECS (init global y MaskInit, cada mascara con su propio espacio).
 - Circuito: MNA + Radau IIA de 3 etapas (metodo de PLECS); fuentes controladas con retencion de orden cero.
 - Bloques discretos cada Ts; el resto (balance i_dc, fuentes) en cada paso fijo.
 - sub=N: paso fijo Ts/N.  retardo=1: atrasa v_inv* una muestra (calculo del DSP).  variable=valor: cambia una variable global.
"""
import sys, re, math, os, subprocess, tempfile, collections
import numpy as np
from plecs_io import *
OCT = 'C:/Users/gajar/OneDrive/Documentos/Plexim/PLECS 5.0 (64 bit)/octave/bin/octave-cli.exe'
op = dict(a.split('=') for a in sys.argv[3:]); sub = int(op.pop('sub', 0)); ret = op.pop('retardo', '0') == '1'
P = leer(sys.argv[1])[0]; des = lambda t: t.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
# ------------------------------------------------ 1. aplanar: bloques, nodos electricos y fuentes de cada entrada
B = {}; esp = {(): None}; src = {}; padre = {}; hoja = {}
def raiz(a):
    while padre.setdefault(a, a) != a: a = padre[a]
    return a
def une(a, b): padre[raiz(a)] = raiz(b)
def lee(s, r, ws):
    for c in comps(s):
        k = r + (attr(c, 'Name'),); B[k] = (c, ws); hoja[k] = r
        if attr(c, 'Type') == 'Subsystem':
            pp = [q for q in c.c if q.k == 'Parameter' and q.c is not None]
            if pp: esp[k] = (ws, [(attr(q, 'Variable'), attr(q, 'Value')) for q in pp], des(attr(c, 'MaskInit') or ''))
            lee(sch(c), k, k if pp else ws)
            for q in comps(sch(c)):
                if attr(q, 'Type') == 'Port': une((k, int(param(q, 'Index'))), (k + (attr(q, 'Name'),), 1))
    def ramas(n, o, el):
        if attr(n, 'DstComponent') is not None:
            d = (r + (attr(n, 'DstComponent'),), int(attr(n, 'DstTerminal')))
            if el: une(o, d)
            else: assert d not in src, d; src[d] = o
        for b in n.c:
            if b.k == 'Branch' and b.c is not None: ramas(b, o, el)
    for w in conns(s): ramas(w, (r + (attr(w, 'SrcComponent'),), int(attr(w, 'SrcTerminal'))), attr(w, 'Type') == 'Wire')
lee(sch(P), (), ())
tipo = lambda k: attr(B[k][0], 'Type')
# ------------------------------------------------ 2. parametros con Octave
NOEV = {'Tag', 'Visibility', 'CustomMessage', 'Inputs', 'HighlightLevel', 'NoMatchingCounterpartAction'}
def octave(t):
    d = tempfile.mkdtemp(); f = d + '/p.m'; open(f, 'w', encoding='latin1', errors='replace').write(t)
    r = subprocess.run([OCT, '--no-gui', '-qf', f], capture_output=True, text=True, timeout=60, cwd=d); assert r.returncode == 0 and 'error' not in r.stderr, r.stderr
    return [[float(v.replace('Inf', 'inf')) for v in l.split()[1:]] for l in r.stdout.split('\n') if l.startswith('#V')]
VAL = {}
def evalua(lista):                                        # [(codigo, [(clave, expresion)])]
    t = ''; cl = []
    for cod, ex in lista:
        t += 'clear all;\n' + cod + '\n'
        for k, e in ex: t += f"printf('#V'); printf(' %.17g', {e}); printf('\\n');\n"; cl.append(k)
    o = octave(t); assert len(o) == len(cl); VAL.update(zip(cl, o))
def exprs(ws):
    o = []
    for k, (c, w) in B.items():
        if w != ws: continue
        for q in c.c:
            if q.k == 'Parameter' and q.c is not None and attr(q, 'Variable') not in NOEV and (attr(q, 'Value') or '').strip(): o.append(((k, attr(q, 'Variable')), attr(q, 'Value')))
    return o
ini = des(attr(P, 'InitializationCommands'))
for a, b in op.items():
    ini, n = re.subn(rf'^(\s*|.*;\s*){a}\s*=[^;]*;', lambda m: f'{m[1]}{a} = {b};', ini, count=1, flags=re.M); assert n, f'no existe {a}'
teo = [q for q in ['teo_Pa', 'teo_Pb', 'teo_Pc', 'teo_In', 'teo_Vdc', 'teo_Van', 'P_IC1', 't_ic1', 'Ts', 'Tsim', 'f_g'] if re.search(rf'(^|;)\s*{q}\s*=', ini, re.M) or q in ('teo_Pa', 'teo_Pb') and 'teo_Pa(m)' in ini]
evalua([(ini, exprs(()) + [(('', q), q) for q in teo] + [(('', 'h'), attr(P, 'FixedStep'))])])
evalua([(''.join(f"{v} = {VAL[k, v][0]!r};\n" for v, _ in pp) + mi, exprs(k)) for k, (w, pp, mi) in [x for x in esp.items() if x[1]]])
v1 = lambda k, n: VAL[k, n][0]
Ts, h = VAL['', 'Ts'][0], VAL['', 'h'][0]
if sub: h = Ts / sub
sub = round(Ts / h); assert abs(sub * h / Ts - 1) < 1e-9, 'Ts no es multiplo del paso fijo'
# ------------------------------------------------ 3. circuito: E y' + G y = Bu u
ELEC = ('Resistor', 'Inductor', 'Capacitor', 'VoltageSource', 'CurrentSource', 'ACVoltageSource', 'Ammeter', 'Voltmeter', 'Switch')
el = [k for k in B if tipo(k) in ELEC]; nod = lambda k, t: raiz((k, t)); N_ = {}
for k in el:
    for t in (1, 2): N_.setdefault(nod(k, t), len(N_))
tier = {nod(k, 1) for k in B if tipo(k) == 'Ground'}
g = {n: n for n in N_}                                    # islas electricas: cada una necesita una referencia
def rg(a):
    while g[a] != a: a = g[a]
    return a
for k in el:
    if tipo(k) != 'Voltmeter': g[rg(nod(k, 1))] = rg(nod(k, 2))
islas = collections.defaultdict(list)
for n in N_: islas[rg(n)].append(n)
ref = {n for n in N_ if n in tier} | {v[0] for v in islas.values() if not any(n in tier for n in v)}
ram = [k for k in el if tipo(k) in ('Inductor', 'VoltageSource', 'ACVoltageSource', 'Ammeter', 'Switch')]; nn = len(N_); I_ = {k: nn + i for i, k in enumerate(ram)}
ctr = [k for k in el if tipo(k) in ('VoltageSource', 'CurrentSource')]; ac = [k for k in el if tipo(k) == 'ACVoltageSource']; U_ = {k: i for i, k in enumerate(ctr + ac)}
M = nn + len(ram); E = np.zeros((M, M)); G_ = np.zeros((M, M)); Bu = np.zeros((M, len(U_))); y = np.zeros(M)
for k in el:
    T = tipo(k); a, b = N_[nod(k, 1)], N_[nod(k, 2)]
    if T == 'Resistor': G_[a, a] += 1/v1(k, 'R'); G_[b, b] += 1/v1(k, 'R'); G_[a, b] -= 1/v1(k, 'R'); G_[b, a] -= 1/v1(k, 'R')
    elif T == 'Capacitor': q = v1(k, 'C'); E[a, a] += q; E[b, b] += q; E[a, b] -= q; E[b, a] -= q
    elif T == 'CurrentSource': Bu[a, U_[k]] -= 1; Bu[b, U_[k]] += 1      # la corriente va de 1 a 2 por dentro
    elif T in ('Inductor', 'VoltageSource', 'ACVoltageSource', 'Ammeter', 'Switch'):
        i = I_[k]; G_[a, i] += 1; G_[b, i] -= 1; G_[i, a] += 1; G_[i, b] -= 1       # i de 1 a 2; v1 - v2
        if T == 'Inductor': E[i, i] = -v1(k, 'L')
        if T in ('VoltageSource', 'ACVoltageSource'): Bu[i, U_[k]] = 1
for n in ref: a = N_[n]; G_[a] = 0; E[a] = 0; Bu[a] = 0; G_[a, a] = 1
for k in el:
    if tipo(k) == 'Capacitor': a, b = N_[nod(k, 1)], N_[nod(k, 2)]; (y.__setitem__(a, y[b] + v1(k, 'v_init')) if nod(k, 2) in ref else y.__setitem__(b, y[a] - v1(k, 'v_init')) if nod(k, 1) in ref else y.__setitem__(a, y[b] + v1(k, 'v_init')))
r6 = math.sqrt(6)
A3 = np.array([[(88-7*r6)/360, (296-169*r6)/1800, (-2+3*r6)/225], [(296+169*r6)/1800, (88+7*r6)/360, (-2-3*r6)/225], [(16-r6)/36, (16+r6)/36, 1/9]]); c3 = A3.sum(1)
nc = len(ctr); llaves = [k for k in el if tipo(k) == 'Switch']
def matrices(cerr):                                       # abierto: i = 0;  cerrado: v = 0
    G = G_.copy()
    for k, z in zip(llaves, cerr):
        if not z: G[I_[k]] = 0; G[I_[k], I_[k]] = 1
    iM = np.linalg.inv(np.kron(np.eye(3), E) + h * np.kron(A3, G)); bb = np.kron(A3[2][None], np.eye(M)) * h
    Py = np.eye(M) - bb @ iM @ np.vstack([G] * 3); Q0 = bb @ iM @ np.vstack([(1 - c) * Bu for c in c3]); Q1 = bb @ iM @ np.vstack([c * Bu for c in c3])
    Q0[:, :nc] += Q1[:, :nc]; return Py, Q0, Q1[:, nc:]   # controladas: ZOH;  AC: orden uno
for k in ctr: assert param(B[k][0], 'DiscretizationBehavior') == '1', k
Vac = np.array([v1(k, 'V') for k in ac]); wac = np.array([v1(k, 'w') for k in ac]); fac = np.array([v1(k, 'phi') for k in ac])
# ------------------------------------------------ 4. senales -> un generador de Python; D = bloque a Ts, C = bloque en cada paso
go = {}
for k in B:
    if tipo(k) == 'Goto': t = (param(B[k][0], 'Tag'), hoja[k] if param(B[k][0], 'Visibility') == '2' else None); assert t not in go, t; go[t] = k
pi_ = {}
for k in B:
    if tipo(k) in ('Input', 'Output'): pi_[hoja[k], int(param(B[k][0], 'Index'))] = k
var = {}; lin = []; act = []; est = []; med = []; tasa = {}
def st(v): est.append(f's{len(est)} = {v!r}'); return f's{len(est) - 1}'
sg = lambda t: re.findall(r'[-+*/]', t)
def inp(k, t):
    assert (k, t) in src, f'entrada sin conectar: {k} {t}'; return sal(*src[k, t])
def sal(k, t=1):
    if (k, t) in var: assert var[k, t] is not None, f'lazo algebraico en {k}'; return var[k, t]
    T = tipo(k); c = B[k][0]
    if T == 'Subsystem': r = inp(pi_[k, t], 1); var[k, t] = r; return r
    if T == 'Input': r = inp(hoja[k], int(param(c, 'Index'))); var[k, t] = r; return r
    if T == 'From': r = inp(go[param(c, 'Tag'), hoja[k] if param(c, 'Visibility') == '2' else None], 1); var[k, t] = r; return r
    if T == 'SignalMux':
        q = tuple(inp(k, i + 2) for i in range(len(re.findall(r'\d+', param(c, 'Width'))) if '[' in param(c, 'Width') else int(param(c, 'Width')))); r = sum((x if isinstance(x, tuple) else (x,) for x in q), ()); var[k, t] = r; return r
    if T == 'SignalDemux': r = inp(k, 1)[t - 2]; var[k, t] = r; return r
    var[k, t] = None; o = f'v{len(var)}'; p = lambda n: v1(k, n); D = None
    if T in ('Voltmeter', 'Ammeter'):
        i = len(med); med.append((N_[nod(k, 1)], N_[nod(k, 2)]) if T == 'Voltmeter' else (I_[k], None)); lin.append((False, f'{o} = m[{i}]')); tasa[o] = False; var[k, t] = o; return o
    tu = lambda u: u if isinstance(u, tuple) else (u,)
    def sale(es, D):                                      # una linea por componente
        r = tuple(f'{o}_{i}' for i in range(len(es))) if len(es) > 1 else (o,)
        for a, e in zip(r, es): lin.append((D, f'{a} = {e}')); tasa[a] = D
        var[k, t] = r if len(es) > 1 else o; return var[k, t]
    def cada(n):                                          # periodo del bloque / Ts
        m = round(p(n) / Ts); assert m >= 1 and abs(m * Ts / p(n) - 1) < 1e-9, (k, 'periodo no multiplo de Ts'); return m
    if T == 'Constant': return sale([repr(x) for x in VAL[k, 'Value']], True)
    if T == 'Clock': return sale(['t'], False)
    if T == 'Step': return sale([f"({p('After')!r} if t >= {p('Time')!r} - 1e-12 else {p('Before')!r})"], False)
    if T == 'SineGenerator': return sale([f"{p('Amplitude')!r}*sin({p('Frequency')!r}*t + {p('Phase')!r})"], False)
    if T == 'DiscreteIntegrator':
        me = int(param(c, 'IntegrationMethod')); z = st(p('x0')); assert cada('SampleTime') == 1
        wr = f' % {p("UpperLimit")!r}' if param(c, 'EnableWrapping') == '2' else ''
        if me == 1: lin.append((True, f'{o} = {z}')); act.append(lambda: f'{z} = ({o} + Ts*{inp(k, 1)}){wr}')
        else:
            u = inp(k, 1); up = st(None); lin.append((True, f'{o} = {z} if {up} is None else ({z} + Ts/2*({up} + {u})){wr}')); act.append(lambda: f'{z} = {o}; {up} = {u}'); assert me == 3
        tasa[o] = True; var[k, t] = o; return o
    if T == 'Delay':
        m = cada('Ts'); assert param(c, 'N') == '1'; z = st(p('X0')); lin.append((True, f'{o} = {z}')); tasa[o] = True; var[k, t] = o
        act.append(lambda: f'{z} = {inp(k, 1)}' + (f' if K % {m} == 0 else {z}' if m > 1 else '')); return o
    if T == 'ZeroOrderHold':
        m = cada('Ts'); us = tu(inp(k, 1)); q = [st(0.0) for _ in us] if m > 1 else []
        r = sale([f'{u} if K % {m} == 0 else {s_}' for u, s_ in zip(us, q)] if m > 1 else list(us), True)
        for s_, a in zip(q, tu(r)): act.append(lambda s_=s_, a=a: f'{s_} = {a}')
        return r
    if T == 'DiscreteTransferFunction':
        nu, de = VAL[k, 'Numerator'], VAL[k, 'Denominator']; assert cada('Ts') == 1 and de[0] == 1; nu = [0.0] * (len(de) - len(nu)) + nu
        u = inp(k, 1); z = [st(0.0) for _ in de[1:]]
        act.append(lambda: '; '.join(f'{z[i]} = {nu[i+1]!r}*{u} - ({de[i+1]!r})*{o}' + (f' + {z[i+1]}' if i + 1 < len(z) else '') for i in range(len(z))))
        return sale([f'{nu[0]!r}*{u} + {z[0]}'], True)
    if T == 'DiscreteMean':
        n = int(p('ns')); assert cada('ts') == 1; es = []
        for u in tu(inp(k, 1)): q = st([0.0] * n); s_ = st(0.0); lin.append((True, f'{s_} += {u} - {q}[K % {n}]; {q}[K % {n}] = {u}')); es.append(f'{s_}/{n}')
        return sale(es, True)
    if T == 'Reference':
        assert cada('t_sample') == 1; hi, lo = p('up_limit'), p('low_limit'); z = st(0.0); er = inp(k, 1)
        lin.append((True, f'{o}s = {p("kp")!r}*{er} + {z}')); ki, kb = p('ki'), p('kbc'); act.append(lambda: f'{z} += Ts*({ki!r}*{er} + {kb!r}*({o} - {o}s))')
        return sale([f'min(max({o}s, {lo!r}), {hi!r})'], True)
    if T in ('Sum', 'Product', 'MinMax'):
        s = param(c, 'Inputs'); s = sg(s) if not s.isdigit() else ['+'] * int(s); us = [tu(inp(k, i + 2)) for i in range(len(s))]; w = max(map(len, us))
        if len(us) == 1: us = [(x,) for x in us[0]]; s = s * len(us); w = 1             # una entrada: opera sobre sus componentes
        assert all(len(u) in (1, w) for u in us), (k, 'anchos distintos'); co = [[u[i % len(u)] for u in us] for i in range(w)]
        if T == 'MinMax': es = [f"{'min' if param(c, 'Operation') == '1' else 'max'}({', '.join(q)})" for q in co]
        else: es = [('0.0' if T == 'Sum' else '1.0') + ''.join(f' {a} {b}' for a, b in zip(s, q)) for q in co]
        return sale(es, all(tasa[x] for u in us for x in u))
    us = tu(inp(k, 2 if T == 'Math' else 1))
    if T == 'Gain': f = lambda u: f"{p('K')!r}*{u}"
    elif T == 'Math': f = lambda u: {'1': f'{u}*{u}', '2': f'sqrt(max({u}, 0.0))'}[param(c, 'Operator')]
    elif T == 'Trigonometry': f = lambda u: f"{'sin' if param(c, 'Operator') == '1' else 'cos'}({u})"
    elif T == 'Saturation': f = lambda u: f"min(max({u}, {p('LowerLimit')!r}), {p('UpperLimit')!r})"
    elif T == 'Lookup1D': xs = st(VAL[k, 'x']); fs = st(VAL[k, 'f(x)']); f = lambda u: f'float(np.interp({u}, {xs}, {fs}))'
    else: raise SystemExit(f'bloque no previsto (o continuo): {T} {k}')
    return sale([f(u) for u in us], all(tasa[u] for u in us))
fu = [inp(k, 3) for k in ctr + llaves]
for k in B:
    if tipo(k) == 'Scope': [inp(k, i + 1) for i in range(int(attr(B[k][0], 'Axes')))]
G1 = {}; hz = {}
for (t, s), k in go.items():
    z = inp(k, 1)
    for i, q in enumerate(z if isinstance(z, tuple) else (z,)): G1['/'.join((s or ())[:2] + (t,)) + (f'#{i}' if isinstance(z, tuple) else '')] = q
i = 0
while i < len(act): act[i] = act[i](); i += 1             # las actualizaciones pueden pedir senales nuevas
for f_ in fu: assert isinstance(f_, str)
need = set(fu)                                            # en pasos intermedios basta lo que alimenta a las fuentes
for D, l in reversed(lin):
    o = l.split(' = ')[0]
    if o in need and not D: need |= set(re.findall(r'\bv\d+(?:_\d+)?\b', l))
cuerpo = [('  ' if not D and l.split(' = ')[0] in need else '  if S: ') + l for D, l in lin]
nom = sorted(G1); cod = 'def gen():\n ' + '\n '.join(est) + '\n F = None; R = None\n while 1:\n  m, t, K, S = yield F, R\n' + '\n'.join(cuerpo) + '\n  if S: ' + '\n  if S: '.join(act) + f"\n  if S: R = ({', '.join(G1[n] for n in nom)},)\n  F = ({', '.join(fu)},)\n"
ns = dict(np=np, sin=math.sin, cos=math.cos, sqrt=math.sqrt, inf=math.inf, Ts=Ts); exec(cod, ns); gn = ns['gen'](); next(gn)
Cm = np.zeros((len(med), M))
for i, (a, b) in enumerate(med): Cm[i, a] = 1; Cm[i, b] -= 1 if b is not None else 0
# ------------------------------------------------ 5. simulacion
K = round(VAL['', 'Tsim'][0] / Ts); H = np.zeros((K, len(nom))); ua = Vac * np.sin(fac); esv = [i for i, k in enumerate(ctr) if 'v_inv' in k[-1]]; ant = None; cache = {}
for n in range(K * sub):
    t = n * h; S = n % sub == 0; F, R = gn.send(((Cm @ y).tolist(), t, n // sub, S)); f_ = np.array(F[:nc]); cerr = tuple(bool(z) for z in F[nc:])
    if cerr not in cache: cache[cerr] = matrices(cerr)
    Py, Q0, Q1 = cache[cerr]
    if ret:                                               # retardo de una muestra en v_inv
        if S: usar = f_[esv] * 0 if ant is None else ant; ant = f_[esv]
        f_[esv] = usar
    if S: H[n // sub] = R
    un = Vac * np.sin(wac * (t + h) + fac); y = Py @ y + Q0 @ np.concatenate([f_, ua]) + Q1 @ un; ua = un
np.savez(sys.argv[2], tiempo=np.arange(K) * Ts, **{n: H[:, i] for i, n in enumerate(nom)}, **{q: np.array(VAL['', q]) for q in teo})
print(f'{os.path.basename(sys.argv[1])}: {len(B)} bloques, {len(el)} elementos electricos, {M} incognitas, paso Ts/{sub}, bloques a Ts: {sum(D for D, _ in lin)}, por paso: {sum(not D for D, _ in lin)}')
