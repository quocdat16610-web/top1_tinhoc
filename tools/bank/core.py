"""Khung khai báo bộ kiểm thử. Lời giải tham chiếu ở đây chỉ dùng để SINH đáp án kiểm thử."""
import random, math
BANK = {}
R = random.Random(20261224)

class Rd:
    """Đọc dữ liệu vào theo token hoặc theo dòng."""
    def __init__(s, t): s.t = t; s.ls = t.split('\n'); s.k = 0; s.tk = t.split(); s.p = 0
    def w(s): s.p += 1; return s.tk[s.p-1]
    def i(s): return int(s.w())
    def n(s, k): return [s.i() for _ in range(k)]
    def arr(s): return s.n(s.i())
    def line(s): s.k += 1; return s.ls[s.k-1] if s.k <= len(s.ls) else ''
    def rest(s): r = s.tk[s.p:]; s.p = len(s.tk); return r

def fmt(x):
    if isinstance(x, bool): raise TypeError('bool')
    if isinstance(x, (list, tuple)): return ' '.join(map(str, x))
    return str(x)

def multi(f):
    """Bài có T bộ dữ liệu, mỗi bộ in một dòng."""
    return lambda r: '\n'.join(fmt(f(r)) for _ in range(r.i()))
def multil(f):
    """Như multi nhưng đọc theo dòng (dùng cho xâu có thể chứa dấu cách)."""
    return lambda r: '\n'.join(fmt(f(r)) for _ in range(int(r.line())))

def TT(edge, rnd, k=20, big=None, reps=2):
    """Gói các bộ dữ liệu con vào tệp có dòng đầu T."""
    out = ['%d\n%s' % (len(edge), '\n'.join(map(str, edge)))] if edge else []
    for _ in range(reps):
        cs = [str(rnd()) for _ in range(k)]; out.append('%d\n%s' % (k, '\n'.join(cs)))
    if big: b = [str(x) for x in big()]; out.append('%d\n%s' % (len(b), '\n'.join(b)))
    return out
def S1(edge, rnd=None, k=5, big=None):
    out = list(map(str, edge))
    if rnd: out += [str(rnd()) for _ in range(k)]
    if big: out += [str(x) for x in big()]
    return out
def ri(a, b): return R.randint(a, b)
def ra(n, a, b): return [R.randint(a, b) for _ in range(n)]
def J(*x):
    """Ghép thành các dòng; list -> một dòng cách nhau bởi dấu cách."""
    return '\n'.join(' '.join(map(str, v)) if isinstance(v, (list, tuple)) else str(v) for v in x)
def NA(a): return J(len(a), a)
def rs(n, al='abcdefghijklmnopqrstuvwxyz'): return ''.join(R.choice(al) for _ in range(n))

def P(id, diff, tag, cx, idea, edge, cons, samples, sol, tests, checker='tokens', note=''):
    assert id not in BANK, id
    BANK[id] = dict(id=id, diff=diff, tag=tag, cx=cx, idea=idea, edge=edge, cons=cons,
                    samples=samples, sol=sol, tests=tests, checker=checker, note=note)
def yn(b, y='Yes', n='No'): return y if b else n
def isp(n):
    if n < 2: return False
    i = 2
    while i*i <= n:
        if n % i == 0: return False
        i += 1
    return True
def fac(n):
    f = []; p = 2
    while p*p <= n:
        while n % p == 0: f.append(p); n //= p
        p += 1
    if n > 1: f.append(n)
    return f
def sieve(n):
    s = bytearray([1])*(n+1); s[0:2] = b'\0\0'[:n+1]
    for i in range(2, int(n**.5)+1):
        if s[i]: s[i*i::i] = bytes(len(range(i*i, n+1, i)))
    return s
