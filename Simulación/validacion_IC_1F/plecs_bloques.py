"""Piezas para escribir modelos .plecs: bloques nativos, cables, mascaras y subsistemas."""
from plecs_io import *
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
def puerto(tipo, n, i, x, y, d='right', fl='off', show='on'):  # show='on': PLECS escribe el nombre en el icono; no repetirlo en la mascara
    c = bloque(tipo, n, x, y, d, fl, show, Index=i, Width=-1); setattr_(pnode(c, 'Index'), 'Show', 'on'); return c
def subsistema(nombre, x, y, frame, ts, partes, show='on'):
    c = bloque('Subsystem', nombre, x, y, 'up', show=show, frame=frame)
    c.c += [N('SampleTime', s_='-1'), N('CodeGenDiscretizationMethod', s_='2'), N('CodeGenTarget', s_='Generic')] + ts
    c.c.append(N('Schematic', c=[N('Location', v='[100, 100; 1300, 700]'), N('ZoomFactor', v='1'), N('SliderPosition', v='[0, 0]'), N('ShowBrowser', v='off'), N('BrowserWidth', v='100')] + partes))
    return c
# OJO: en PLECS, Sum, Product, Math y MinMax estan derechos con Direction = up; los demas, con right.
suma = lambda n, x, y, s, **k: bloque('Sum', n, x, y, 'up', IconShape=1, Inputs=s, DataType=10, DataTypeOverflowMode=1, **k)
prod = lambda n, x, y, s='**', **k: bloque('Product', n, x, y, 'up', IconShape=1, Inputs=s, DataType=11, DataTypeOverflowMode=1, **k)
gan = lambda n, x, y, K, **k: bloque('Gain', n, x, y, K=K, Multiplication=1, OutputDataType=10, DataTypeOverflowMode=1, GainDataType=11, **k)
def integ(n, x, y, x0, met, wrap=None):
    return bloque('DiscreteIntegrator', n, x, y, show='on', ExternalReset=1, InitialConditionSource=1, x0=x0, ShowStatePort=1, EnableWrapping=2 if wrap else 1, UpperLimit=wrap or 'inf', LowerLimit='0' if wrap else '-inf', IntegrationMethod=met, SampleTime='Ts')
tag = lambda t, x, y, k='From', n=None, d='right': bloque(k, n or f"{k[0]}_{t}", x, y, d, Tag=t, Visibility=2, NoMatchingCounterpartAction=1 if k == 'From' else 2, CustomMessage='', HighlightLevel=0)
trig = lambda n, x, y, o: bloque('Trigonometry', n, x, y, Operator=o, Unit=1)
nota = lambda x, y, t: N('Annotation', c=[N('Name', s_=q_(f'<html><body><p><span style=" font-size:10pt; font-weight:600;">{t}</span></p></body></html>')), N('Position', v=f'[{x}, {y}]')])
math = lambda n, x, y, o: bloque('Math', n, x, y, 'up', Operator=o)                  # 1: cuadrado, 2: raiz
minmax = lambda n, x, y, o, **k: bloque('MinMax', n, x, y, 'up', Operation=o, Inputs=2, **k)
zoh = lambda n, x, y, d='right', Ts='Ts', **k: bloque('ZeroOrderHold', n, x, y, d, Ts=Ts, **k)
mux = lambda n, x, y, w: bloque('SignalMux', n, x, y, Width=w)
demux = lambda n, x, y, w: bloque('SignalDemux', n, x, y, fl='on', Width=w)
def texto_init(P): return next(n for n in P.c if n.c is None and n.k == 'InitializationCommands')
def des_(s): return s.replace('\\n', '\n').replace('\\"', '"').replace('\\\\', '\\')
# ---- cables ortogonales: hilo() calcula las esquinas a partir de la posicion de los terminales
def _anc(c): w = param(c, 'Width'); return len(re.findall(r'\d+', w)) if '[' in w else int(w)
def tpos(c, n):
    x, y = nums(attr(c, 'Position')); t = attr(c, 'Type'); T = terms(c)
    if T: a, b = nums(attr(T[n - 1], 'Position')); return x + a, y + b
    if t in ('Sum', 'Product', 'MinMax', 'Math'):
        if n == 1: return x + 20, y
        i = param(c, 'Inputs') if t != 'Math' else '1'; k = int(i) if i.isdigit() else len(re.findall(r'[-+*/]', i)); return x - 20, y - 5 * (k - 1) + 10 * (n - 2)
    if t in ('SignalMux', 'SignalDemux'):
        s = 1 if t == 'SignalMux' else -1
        return (x + 7 * s, y) if n == 1 else (x - 7 * s, y - 5 * (_anc(c) - 1) + 10 * (n - 2))
    if t == 'Scope': return x - 20, y - 5 * (int(attr(c, 'Axes')) - 1) + 10 * (n - 1)
    if t == 'Goto' and attr(c, 'Direction') == 'left': return x + 15, y
    if t in ('Goto', 'Output'): return x - 15, y
    if t in ('From', 'Input', 'Constant', 'Clock', 'SineGenerator', 'Step'): return x + 15, y
    return (x - 20, y) if n == 1 else (x + 20, y)
def hilo(L, a, t, *dst, x=None):                          # dst: (bloque, terminal); x: columna del tramo vertical
    d = {attr(b, 'Name'): b for b in L if b.k == 'Component'}; p = tpos(d[a], t); q = [tpos(d[b], n) for b, n in dst]
    xm = x if x is not None else round((p[0] + min(u[0] for u in q)) / 10) * 5
    f = lambda v: f'{v:g}'
    if len(dst) == 1: L.append(cable(a, t, dst[0], pts=None if p[1] == q[0][1] else f'{f(xm)}, {f(p[1])}; {f(xm)}, {f(q[0][1])}')); return
    L.append(cable(a, t, *[(b, n) if u[1] == p[1] else (b, n, f'{f(xm)}, {f(u[1])}') for (b, n), u in zip(dst, q)], pts=f'{f(xm)}, {f(p[1])}'))
