"""Lectura/escritura de .plecs como arbol (equivalente a plecs_io.pm)."""
import re, copy
class N:
    def __init__(s,k,c=None,s_=None,v=None): s.k=k;s.c=c;s.s=s_;s.v=v
    def val(s): return s.s if s.s is not None else s.v
def leer(f):
    L=[l.rstrip('\r\n') for l in open(f,encoding='utf8',newline='\n')]
    i=0
    def blo():
        nonlocal i
        o=[]
        while i<len(L):
            l=L[i]
            if re.match(r'^\s*\}\s*$',l): i+=1; return o
            if not l.strip(): i+=1; continue
            m=re.match(r'^\s*(\w+)\s*\{\s*$',l)
            if m: i+=1; o.append(N(m[1],c=blo())); continue
            m=re.match(r'^\s*(\w+)\s+(.*?)\s*$',l); assert m,(i,l)
            k,v=m[1],m[2]; i+=1; q=v.startswith('"')
            while i<len(L) and re.match(r'^[ \t]*"',L[i]): v+='\n'+L[i]; i+=1
            if q: o.append(N(k,s_=''.join(re.findall(r'"((?:[^"\\]|\\.)*)"',v))))
            else: o.append(N(k,v=v))
        return o
    return blo()
def emitir(it,ind=0):
    o=[];sp=' '*ind
    for n in it:
        if n.c is not None: o.append(f'{sp}{n.k} {{\n{emitir(n.c,ind+2)}{sp}}}\n'); continue
        p=n.k.ljust(13)+' ' if len(n.k)<13 else n.k+' '
        if n.s is not None:
            t=[];s=n.s
            while len(s)>72:
                m=72
                while m>1 and s[m-1]=='\\': m-=1
                t.append(s[:m]);s=s[m:]
            t.append(s)
            o.append(f'{sp}{p}"{t[0]}"\n'+''.join(f'"{x}"\n' for x in t[1:]))
        else: o.append(f'{sp}{p}{n.v}\n')
    return ''.join(o)
def escribir(a,f): open(f,'w',encoding='utf8',newline='\n').write(emitir(a))
def attr(b,k,d=None):
    for n in b.c:
        if n.c is None and n.k==k: return n.val()
    return d
def setattr_(b,k,v,s=False):
    for n in b.c:
        if n.c is None and n.k==k: n.s,n.v=(v,None) if s else (None,v); return
    p=0
    while p<len(b.c) and b.c[p].c is None: p+=1
    b.c.insert(p,N(k,s_=v) if s else N(k,v=v))
def pnode(b,k):
    for n in b.c:
        if n.k=='Parameter' and n.c is not None and attr(n,'Variable')==k: return n
def param(b,k):
    p=pnode(b,k); return attr(p,'Value') if p else None
def setparam(b,k,v):
    p=pnode(b,k); assert p,(attr(b,'Name'),k); setattr_(p,'Value',v,True)
def sch(b): return next(n for n in b.c if n.k=='Schematic' and n.c is not None)
def comps(s): return [n for n in s.c if n.k=='Component' and n.c is not None]
def conns(s): return [n for n in s.c if n.k=='Connection' and n.c is not None]
def terms(b): return [n for n in b.c if n.k=='Terminal' and n.c is not None]
def get(s,n): return next(c for c in comps(s) if attr(c,'Name')==n)
def nums(t): return [float(x) for x in re.findall(r'-?[\d.]+(?:e-?\d+)?',t or '')]
clon=copy.deepcopy
