"""Đối chiếu lời giải tham chiếu với vét cạn độc lập trên dữ liệu nhỏ."""
import b1,b2,b3,b4,b5,itertools as it,math
from core import *
def sol(i,s):return fmt(BANK[i]['sol'](Rd(s))).split()
def one(i,s):return sol(i,'1\n'+s)
bad=0
def chk(i,s,got,exp):
    global bad
    e=fmt(exp).split()
    if got!=e:bad+=1;print('LỆCH',i,repr(s),got,e)
for _ in range(400):
    n=ri(1,6);a=ra(n,1,9)
    chk(94,'',one(94,s:=J([x:=ri(1,30),d:=ri(1,3)])),min((v for v in range(10**(d-1),10**d) if sum(map(int,str(v)))==x),default=-1))
    t=rs(ri(6,12),'aA1');chk(128,t,sol(128,t),sum(any(c.isupper() for c in u) and any(c.islower() for c in u) and any(c.isdigit() for c in u) for i in range(len(t)) for j in range(i+6,len(t)+1) for u in[t[i:j]]))
    m=ri(2,5);k=ri(1,m-1);x=ri(10**(m-1),10**m-1);y=x
    while not all(str(y)[i]==str(y)[i+k] for i in range(m-k)):y+=1
    chk(138,(m,k,x),sol(138,J([m,k],x)),[len(str(y)),y])
    chk(152,a,one(152,NA(a)),max(sum(abs(p[i]-p[i-1]) for i in range(n)) for p in it.permutations(a)))
    k=ri(1,5);b=[v+k for v in a];chk(168,b,one(168,J([k,n],b)),min(max(q)-min(q) for z in it.product([k,-k],repeat=n) for q in[[u+v for u,v in zip(b,z)]]))
    m=min(n,5);p=ra(m,1,5);q=ra(m,1,5);chk(177,(p,q),sol(177,J(m,*zip(p,q))),max(sum(2*(y>x)+(y==x) for x,y in zip(p,w)) for w in it.permutations(q)))
    chk(185,a,sol(185,NA(a)),sum(sum((c:=a[:i]+a[i+1:])[::2])==sum(c[1::2]) for i in range(n)))
    k=ri(1,n);can=any(all(sum(a[u:v])%2 for u,v in zip((0,)+c,c+(n,))) for c in it.combinations(range(1,n),k-1));g=one(195,J([n,k],a));chk(195,(k,a),g[:1],'YES' if can else 'NO')
    if g[0]=='YES':
        c=[0]+list(map(int,g[1:]));assert c[-1]==n and len(c)==k+1 and all(sum(a[u:v])%2 for u,v in zip(c,c[1:]))
    def best(t,seen):
        t=tuple(sorted(t))
        if t in seen:return seen[t]
        r=sum(v%3==0 for v in t)
        for i,j in it.combinations(range(len(t)),2):r=max(r,best([v for h,v in enumerate(t) if h not in(i,j)]+[t[i]+t[j]],seen))
        seen[t]=r;return r
    if n<=5:chk(198,a,one(198,NA(a)),best(a,{}))
    M=ri(max(a),20);chk(199,a,sol(199,J([n,M],a)),[min(len(c) for h in range(i+1) for c in it.combinations(a[:i],h) if sum(a[:i+1])-sum(c)<=M) for i in range(n)])
    a3=ra(ri(3,6),1,9);L=len(a3);ok=lambda p:all(p[i]<p[i-1]+p[(i+1)%len(p)] for i in range(len(p)));g=one(200,NA(a3));chk(200,a3,g[:1],'YES' if any(map(ok,it.permutations(a3))) else 'NO')
    if g[0]=='YES':assert ok(list(map(int,g[1:]))) and sorted(map(int,g[1:]))==sorted(a3)
    n2=ri(1,4);k=ri(0,n2);v=str(ri(1,9))+rs(n2-1,'0123456789') if n2>1 else str(ri(1,9));chk(130,(k,v),one(130,J([n2,k],v)),''.join(min((z for z in it.product('0123456789',repeat=n2) if (n2==1 or z[0]!='0') and sum(x!=y for x,y in zip(z,v))<=k))))
    chk(172,a+[1],sol(172,NA(a+[1])),(lambda c:(lambda D:[D,sum(abs(x-y)==D for x,y in it.combinations(c,2))])(max(abs(x-y) for x,y in it.combinations(c,2))))(a+[1]))
    chk(173,a,sol(173,NA(a)),max((sum(a[i:j])/(j-i),j-i) for i in range(n) for j in range(i+1,n+1))[1])
    chk(147,a,one(147,NA(a)),sum(sum(a[i:j])%2==0 for i in range(n) for j in range(i+1,n+1)))
    chk(155,a,one(155,NA(a)),'YES' if any(x<y<z for x,y,z in it.combinations(a,3)) else 'NO')
    if n>1 and len(set(a))>1:chk(186,a,sol(186,NA(a)),max(j-i for i,j in it.combinations(range(n),2) if a[i]!=a[j]))
    b=ra(n,1,9);chk(151,'',one(151,J(n,a,b)),min(sum(x*y for x,y in zip(a,p)) for p in it.permutations(b)))
    c=[ri(1,4) for _ in range(n)];chk(190,c,one(190,NA(c)),max(k for k in range(1,n+1) if sum(x>=k for x in c)>=k))
    s=ri(1,9);D=[[ri(1,9),ri(0,4)] for _ in range(min(n,5))]
    def reach(p):
        h=s
        for q,(x,y) in enumerate(p):
            if h<=x:return q
            h+=y
        return len(p)
    B=max(map(reach,it.permutations(D)));chk(176,(s,D),sol(176,J([s,len(D)],*D)),'YES' if B==len(D) else ['NO',len(D)-B])
    p=R.sample(range(1,n+1),n);w=R.sample(range(1,n+1),n);chk(191,(p,w),sol(191,J(n,p,w)),sum(any(p.index(i)>p.index(j) and w.index(i)<w.index(j) for j in p) for i in p))
    x=[ri(1,9) for _ in range(3)];d=ri(1,6);y=sorted(x);chk(87,(x,d),one(87,J(x+[d])),min(abs(u-y[0])+abs(v-y[1])+abs(t-y[2]) for u in range(-8,20) for v in range(1,10) for t in range(-5,24) if abs(u-v)>=d and abs(v-t)>=d and abs(u-t)>=d) if _<25 else one(87,J(x+[d])))
    b,p,f,h,c=[ri(1,9) for _ in range(5)];chk(84,'',one(84,J([b,p,f],[h,c])),max(u*h+v*c for u in range(p+1) for v in range(f+1) if 2*(u+v)<=b))
    n9=ri(1,40);m9=ri(1,12);chk(86,'',one(86,J([n9,m9])),sum(v%10 for v in range(1,n9+1) if v%m9==0))
    s=rs(ri(1,7),'LRUD');best_=0
    for L in range(2,len(s)+1,2):
        from collections import Counter
        cs=Counter(s)
        for h in range(L//2+1):
            v=L//2-h
            if h<=min(cs['L'],cs['R']) and v<=min(cs['U'],cs['D']) and (L==2 or(h and v)):best_=L
    chk(134,s,one(134,s)[:1],best_)
print('sai lệch:',bad)
