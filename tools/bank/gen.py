"""Sinh assets/bank: chỉ mục (không có toàn văn đề) và bộ kiểm thử. Dừng lại nếu một lời giải tham chiếu lệch ví dụ trong sách."""
import sys, json, gzip, os, time
import b1, b2, b3, b4, b5
from core import *
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'bank')
os.makedirs(OUT + '/t', exist_ok=True)
ANY = {'composite2', 'firstdigit', 'robot', 'ebne', 'teams', 'rps', 'kstring', 'oddsplit', 'circle', 'pairzero'}
T = [l.rstrip('\n').split('|') for l in open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'titles.txt'), encoding='utf-8')]
assert len(T) == 200 and sorted(BANK) == list(range(1, 201))
idx = []; tot = 0
def dump(path, o):
    with open(path, 'wb') as f:
        with gzip.GzipFile(filename='', fileobj=f, mode='wb', mtime=0) as g: g.write(json.dumps(o, ensure_ascii=False, separators=(',', ':')).encode())
for i in range(1, 201):
    p = BANK[i]; t0 = time.time()
    for a, b in p['samples']:
        o = fmt(p['sol'](Rd(a)))
        if p['checker'] not in ANY and o.split() != b.split(): sys.exit(f'Bài {i}: lệch ví dụ {a!r}: {o!r} != {b!r}')
    seen = set(a for a, _ in p['samples']); ts = []
    for a in p['tests']():
        a = str(a)
        if a in seen: continue
        seen.add(a); ts.append([a + '\n', fmt(p['sol'](Rd(a))) + '\n'])
    d = f'{OUT}/t/{i:03d}.json.gz'
    dump(d, dict(samples=[[a + '\n', b + '\n'] for a, b in p['samples']], tests=ts))
    s = os.path.getsize(d); tot += s
    if s > 300000 or time.time() - t0 > 4: print('nặng', i, s, round(time.time() - t0, 1))
    if len(ts) < 3: print('ít ca', i, len(ts))
    pg = int(T[i-1][1]); nx = int(T[i][1]) if i < 200 else pg
    idx.append(dict(id=i, title=T[i-1][0], page=pg, diff=p['diff'], tag=p['tag'], cx=p['cx'], idea=p['idea'], edge=p['edge'], cons=p['cons'], checker=p['checker'], note=p['note'], nTests=len(ts) + len(p['samples'])))
dump(OUT + '/index.json.gz', idx)
from collections import Counter
print('xong', tot, Counter(x['diff'] for x in idx), sum(x['nTests'] for x in idx), sorted({x['checker'] for x in idx}), Counter(x['tag'] for x in idx))
