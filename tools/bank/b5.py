from core import *
from collections import Counter
def _170(r):
    n=r.i();e=sorted([(int(r.w()),1) for _ in range(n)]+[(int(r.w()),0) for _ in range(n)]);c=b=0
    for _,k in e:
        c+=1 if k else -1;b=max(b,c)
    return b
def _170g(n):
    A=[];B=[]
    for _ in range(n):
        a=ri(1,1437//2)*2;b=ri(a//2,719)*2+1
        A.append('%02d%02d'%divmod(a,60));B.append('%02d%02d'%divmod(b,60))
    return J(n,A,B)
P(170,3,'Hai con trỏ','O(N log N)','Sắp xếp riêng giờ đến và giờ đi; quét theo thời gian, xe đến thì tăng số xe đang đỗ, xe đi thì giảm; lấy giá trị lớn nhất','Giờ viết "0935" nên đọc thành số 935; các xe chồng thời gian hoàn toàn','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^4; 0000 < A[i] < B[i] ≤ 2359',
 [('2\n6\n0900 0940 0950 1100 1500 1800\n0910 1200 1120 1130 1900 2000\n3\n0900 1100 1235\n1000 1200 1240','3\n1')], multi(_170), lambda:TT(['1\n0001\n2359','2\n0800 0802\n0801 0803','3\n0800 0802 0804\n0805 0807 0809'],lambda:_170g(ri(1,10)),20,big=lambda:[_170g(10000)]),
 note='Đề không nói rõ khi một xe đến đúng lúc xe khác rời đi thì có dùng chung chỗ được không, nên bộ kiểm thử không có thời điểm đến trùng thời điểm đi.')
def _171(r):
    n=r.i();s=set(r.n(r.i()))|set(r.n(r.i()));return yn(len(s)==n,'YES','NO')
def _171g(n):
    f=lambda:(lambda p:J([p]+R.sample(range(1,n+1),p)))(ri(n//2,n));return J(n,f(),f())
P(171,1,'Tập hợp','O(n)','Đánh dấu các cấp độ của cả hai người rồi kiểm tra mọi cấp độ từ 1 tới n đều được đánh dấu','p = 0 hoặc q = 0','1 ≤ n ≤ 100; 0 ≤ p, q ≤ n',
 [('4\n3 1 2 3\n2 2 4','YES'),('4\n3 1 2 3\n2 2 3','NO')], _171, lambda:S1(['1\n0\n1 1','1\n0\n0','2\n0\n2 2 1'],lambda:_171g(ri(1,6)),6,big=lambda:[_171g(100)]))
def _172(r):
    a=r.arr();m,M=min(a),max(a);n=len(a);return [M-m,a.count(m)*a.count(M) if m<M else n*(n-1)//2]
P(172,2,'Đếm','O(n)','Độ lệch tối đa là max − min; số cặp bằng số phần tử max nhân số phần tử min','Tất cả bằng nhau thì số cặp là n(n − 1)/2; cần long long','2 ≤ n ≤ 2·10^5; 1 ≤ b[i] ≤ 10^9',
 [('2\n1 2','1 1'),('3\n1 4 5','4 1'),('5\n3 1 2 3 1','2 4')], _172, lambda:S1(['2\n5 5','4\n1000000000 1000000000 1 1',NA([7]*100000)],lambda:NA(ra(ri(2,30),1,5)),4,big=lambda:[NA(ra(100000,1,2))]))
def _173(r):
    a=r.arr();m=max(a);b=c=0
    for x in a:
        c=c+1 if x==m else 0;b=max(b,c)
    return b
P(173,2,'Quan sát','O(N)','Trung bình lớn nhất chính là giá trị lớn nhất; đếm đoạn liên tiếp dài nhất gồm toàn giá trị này','Giá trị lớn nhất xuất hiện ở nhiều đoạn rời nhau','1 ≤ N ≤ 10^5; 0 ≤ A[i] ≤ 10^9',
 [('5\n6 1 6 6 0','2')], _173, lambda:S1(['1\n0','3\n0 0 0','6\n5 5 1 5 5 5','4\n1 1 1 2'],lambda:NA(ra(ri(1,30),1,3)),4,big=lambda:[NA(ra(100000,1,2))]))
def _174(r):
    a=r.arr();g=[[i+1 for i,x in enumerate(a) if x==k] for k in(1,2,3)];t=list(zip(*g))
    return '\n'.join([str(len(t))]+[' '.join(map(str,x)) for x in t])
P(174,1,'Đếm phân phối','O(N)','Chia chỉ số học sinh vào ba danh sách theo năng khiếu; số đội là độ dài nhỏ nhất','Thiếu một loại thì in 0','1 ≤ N ≤ 5000; 1 ≤ A[i] ≤ 3',
 [('7\n1 3 1 3 2 1 2','2\n3 5 2\n6 7 4'),('4\n2 1 1 2','0')], _174, lambda:S1(['1\n1','3\n3 2 1'],lambda:NA(ra(ri(3,30),1,3)),4,big=lambda:[NA(ra(5000,1,3))]), checker='teams')
P(175,2,'Sắp xếp','O(n log n)','Đáp án là max của (ba số lớn nhất) và (hai số nhỏ nhất nhân số lớn nhất)','Hai số âm nhân nhau thành dương; toàn số âm','3 ≤ n ≤ 100; |a_i| ≤ 1000',
 [('6\n5 2 10 1 3 2','150'),('4\n3 -3 4 -1','12')], lambda r:(lambda a:max(a[-1]*a[-2]*a[-3],a[0]*a[1]*a[-1]))(sorted(r.arr())), lambda:S1(['3\n-1 -2 -3','3\n0 -5 7','4\n-10 -9 1 2','3\n1000 1000 1000','5\n-1 -2 -3 -4 -5'],lambda:NA(ra(ri(3,100),-1000,1000)),4))
def _176(r):
    s,n=r.n(2);d=sorted((r.i(),r.i()) for _ in range(n))
    for i,(x,y) in enumerate(d):
        if s<=x:return f'NO\n{n-i}'
        s+=y
    return 'YES'
def _176g(n,s,m):return J([s,n],*[[ri(1,m),ri(0,m//max(1,n)*2+1)] for _ in range(n)])
P(176,2,'Tham lam','O(n log n)','Đánh các con rồng theo sức mạnh tăng dần, thắng con nào cộng thêm sức mạnh con đó','Bằng nhau là không thắng; khi thua phải in số rồng còn lại','1 ≤ n ≤ 10^3; 1 ≤ s, x[i] ≤ 10^4; 0 ≤ y[i] ≤ 10^4',
 [('2 2\n1 99\n100 0','YES'),('10 1\n100 100','NO\n1')], _176, lambda:S1(['5 1\n5 5','5 1\n4 0','10 3\n30 1\n5 10\n15 20'],lambda:_176g(ri(2,10),ri(5,30),50),5,big=lambda:[_176g(1000,500,10**4)]))
def _177(r):
    n=r.i();a=[];b=[]
    for _ in range(n):a.append(r.i());b.append(r.i())
    a.sort(reverse=True);b.sort(reverse=True);s=lambda x,y:2 if y>x else int(y==x)
    d=[0]
    for i in range(n):
        e=[-1]*(i+2)
        for j in range(i+1):
            e[j+1]=max(e[j+1],d[j]+s(a[i],b[j]));e[j]=max(e[j],d[j]+s(a[i],b[n-1-(i-j)]))
        d=e
    return max(d)
P(177,4,'Tham lam','O(n log n)','Sắp xếp hai đội; so người mạnh nhất, nếu thắng thì đấu luôn, nếu không thì so người yếu nhất, không thắng được nữa thì cho người yếu nhất của B gặp người mạnh nhất của A','Trận hòa được 1 điểm; tất cả bằng nhau cho n điểm','1 ≤ n ≤ 10^3; 1 ≤ a[i], b[i] ≤ 100',
 [('4\n7 8\n5 6\n4 3\n9 4','5')], _177, lambda:S1(['1\n5 5','1\n6 5','3\n1 1\n2 2\n3 3','2\n2 2\n3 1'],lambda:(lambda n:J(n,*[ra(2,1,8) for _ in range(n)]))(ri(2,12)),8,big=lambda:[J(1000,*[ra(2,1,100) for _ in range(1000)])]))
P(178,2,'Đếm phân phối','O(N)','Đếm tần số (giá trị từ −100 tới 100 nên cộng lệch 100), tìm tần số lớn nhất rồi in các giá trị đạt nó','Số âm; tất cả khác nhau thì in hết','1 ≤ N ≤ 10^5; |A[i]| ≤ 100',
 [('10\n1 1 2 7 2 2 1 3 7 7','1 2 7')], lambda r:(lambda c:sorted(k for k in c if c[k]==max(c.values())))(Counter(r.arr())), lambda:S1(['1\n-100','3\n3 -1 2','4\n-5 -5 100 100'],lambda:NA(ra(ri(5,40),-3,3)),4,big=lambda:[NA(ra(60000,-100,100))]))
def _179(r):
    n,k=r.n(2);a=r.n(n);return '\n'.join(str(min(a[i:i+k])) for i in range(n-k+1))
P(179,2,'Cửa sổ trượt','O(n·k) hoặc O(n)','Với mỗi vị trí i lấy min của k phần tử từ i; có thể dùng deque để đạt O(n)','k = 1 in lại dãy; k = n chỉ in một số','1 ≤ k ≤ n ≤ 10^3; 1 ≤ A[i] ≤ 100',
 [('5 3\n2 1 5 3 4','1\n1\n3')], _179, lambda:S1(['1 1\n5','3 1\n3 2 1','3 3\n3 2 1'],lambda:(lambda n:J([n,ri(1,n)],ra(n,1,100)))(ri(2,40)),4,big=lambda:[J([1000,300],ra(1000,1,100))]))
def _180(r):
    d=[tuple(r.n(2)) for _ in range(r.i())];l=min(x for x,_ in d);h=max(y for _,y in d)
    return d.index((l,h))+1 if (l,h) in d else -1
def _180g(n):
    d={tuple(sorted(ra(2,1,30))) for _ in range(n)}
    if ri(0,1):d.add((1,30))
    d=list(map(list,sorted(d)));R.shuffle(d);return J(len(d),*d)
P(180,1,'Mảng','O(n)','Tìm L nhỏ nhất và R lớn nhất, rồi tìm đoạn có đúng hai đầu mút đó','Một đoạn duy nhất thì chính nó là đáp án','1 ≤ n ≤ 100; 1 ≤ L[i] ≤ R[i] ≤ 10^9',
 [('3\n1 1\n2 2\n3 3','-1'),('6\n1 5\n2 3\n1 10\n7 10\n7 7\n10 10','3')], _180, lambda:S1(['1\n5 5','2\n1 3\n2 1000000000'],lambda:_180g(ri(2,100)),6))
def _181(r):
    n,q=r.n(2);p=[0]
    for x in r.n(n):p.append(p[-1]+x)
    return '\n'.join(str(-p[r.i()-1]+p[r.i()]) for _ in range(q))
def _181g(n,q,m):return J([n,q],ra(n,-m,m),*[sorted(ra(2,1,n)) for _ in range(q)])
P(181,2,'Tổng tiền tố','O(N + Q)','Tính mảng tổng tiền tố S, đáp án là S[r] − S[l − 1]','l = 1; l = r; tính lại từng đoạn sẽ quá thời gian','1 ≤ N, Q ≤ 10^5; |A_i| ≤ 10^3; 1 ≤ l ≤ r ≤ N',
 [('5 3\n1 3 -4 5 -2\n1 4\n2 5\n3 3','5\n2\n-4')], _181, lambda:S1(['1 1\n-7\n1 1'],lambda:_181g(ri(2,15),10,20),4,big=lambda:[_181g(50000,50000,1000)]))
def _182(r):
    n,m=r.n(2);L=[i-1 for i in range(n+2)];N=[i+1 for i in range(n+2)];L[0]=0
    for _ in range(m):
        i,j=r.n(2);N[L[i]]=N[i];L[N[i]]=L[i];l=L[j];N[l]=i;L[i]=l;N[i]=j;L[j]=i
    return '\n'.join(f'{L[i]} {N[i] if N[i]<=n else 0}' for i in range(1,n+1))
def _182g(n,m):return J([n,m],*[R.sample(range(1,n+1),2) for _ in range(m)])
P(182,3,'Danh sách liên kết','O(n + m)','Lưu người bên trái và bên phải của mỗi người; mỗi lượt gỡ i ra rồi chèn vào bên trái j','i vốn đã đứng ngay bên trái j; người đầu và cuối hàng có hàng xóm 0','1 ≤ n, m ≤ 10^5; i ≠ j',
 [('4 3\n1 3\n4 1\n3 4','4 0\n0 3\n2 4\n3 1')], _182, lambda:S1(['2 1\n1 2','2 1\n2 1','3 2\n1 2\n3 1'],lambda:_182g(ri(2,8),ri(1,12)),5,big=lambda:[_182g(50000,50000)]))
def _183(r):
    f={}
    for _ in range(r.i()):x=r.i();f[x]=r.i()
    o=[]
    while True:
        z,t=r.n(2)
        if z==0:break
        x=z;p=[]
        while x in f and len(p)<=len(f):
            x=f[x];p.append(x)
            if x==z:break
        o.append(f'Yes {p.index(t)}' if p and p[-1]==z and t in p else 'No')
    return '\n'.join(o)
def _183g(n,q):
    ids=list(range(1,n+1));R.shuffle(ids);f=[];i=0
    while i<n:
        k=min(ri(2,max(2,n//2)),n-i)
        c=ids[i:i+k]
        if k==1:f.append([c[0],ids[0]])
        elif ri(0,3)==0 and i:f+=[[a,b] for a,b in zip(c,c[1:]+[ids[0]])]
        else:f+=[[a,b] for a,b in zip(c,c[1:]+c[:1])]
        i+=k
    R.shuffle(f);g=dict(f);qs=[]
    def reach(a,b):
        seen=set();x=a
        while x not in seen:
            seen.add(x);x=g[x]
            if x==b:return True
        return False
    while len(qs)<q:
        z,t=R.sample(range(1,n+1),2)
        if reach(z,t)==(reach(z,z) and reach(z,t)):qs.append([z,t])   # bỏ truy vấn mà đề và lời giải trong sách hiểu khác nhau
    return J(n,*f,*qs,'0 0')
P(183,3,'Đồ thị','O(n) mỗi truy vấn','Đi theo mũi tên từ z tới khi quay lại z; nếu trên đường gặp t thì khoảng cách là số bước trừ 1','Đi được từ z tới t nhưng không quay lại z thì không phải vòng tròn: phải giới hạn số bước để không lặp vô hạn','2 ≤ n < 10^4; x ≠ y; dữ liệu kết thúc bằng 0 0',
 [('6\n1 2\n2 3\n3 1\n10 11\n100 10\n11 100\n1 100\n2 3\n0 0','No\nYes 0')], _183, lambda:S1(['2\n1 2\n2 1\n1 2\n2 1\n0 0','3\n1 2\n2 3\n3 2\n2 1\n2 3\n0 0'],lambda:_183g(ri(4,12),8),5,big=lambda:[_183g(5000,30)]),
 note='Đề ghi z, t ≤ n nhưng ví dụ có số hiệu 100 khi n = 6: đừng khai báo mảng chỉ có n phần tử. Trường hợp đi được từ z tới t nhưng không quay lại được z: đề nói là No, lời giải trong sách in Yes; bộ kiểm thử không có trường hợp này.')
def _184(r):
    d={};c=0
    for _ in range(r.i()):
        x,s=r.n(2);c+=d.get(x,s)!=s;d[x]=s
    return c
P(184,1,'Đếm phân phối','O(N)','Nhớ vị trí lần gần nhất của mỗi con bò, khác với lần quan sát mới thì tăng đếm','Lần quan sát đầu tiên không tính là băng qua','1 ≤ N ≤ 10^5; số hiệu bò từ 1 đến 100000',
 [('8\n3 1\n3 0\n6 0\n2 1\n4 1\n3 0\n4 0\n3 1','3')], _184, lambda:S1(['1\n100000 1','2\n1 0\n1 0'],lambda:(lambda n:J(n,*[[ri(1,4),ri(0,1)] for _ in range(n)]))(ri(3,40)),4,big=lambda:[J(80000,*[[ri(1,10**5),ri(0,1)] for _ in range(80000)])]))
def _185(r):
    a=r.arr();R_=[0,0];L=[0,0];c=0
    for i,x in enumerate(a):R_[i&1]+=x
    for i,x in enumerate(a):
        R_[i&1]-=x;c+=L[0]+R_[1]==L[1]+R_[0];L[i&1]+=x
    return c
P(185,3,'Tổng tiền tố','O(N)','Khi bỏ phần tử i, các phần tử phía sau đổi tính chẵn lẻ vị trí; dùng tổng chẵn/lẻ của phần trước và phần sau để so sánh','N = 1: dãy còn lại rỗng, hai tổng đều bằng 0','1 ≤ N ≤ 10^5; 1 ≤ a_i ≤ 10^4',
 [('7\n5 5 4 5 5 5 6','2')], _185, lambda:S1(['1\n7','2\n1 1','3\n2 2 2',NA([1]*99999)],lambda:NA(ra(ri(3,15),1,2)),6,big=lambda:[NA(ra(100000,1,2))]),
 note='Phần "Đầu ra" trong sách chép nhầm từ bài 184; yêu cầu đúng là in số phần tử tốt.')
def _186(r):
    a=r.arr();n=len(a);return max(j for j in range(n) if a[j]!=a[0] or a[n-1-j]!=a[-1])
P(186,2,'Quan sát','O(N)','Cặp xa nhất luôn chứa nhà đầu hoặc nhà cuối: tìm nhà xa nhất khác màu nhà 1 và nhà xa nhất khác màu nhà N','Nhà 1 và nhà N khác màu cho N − 1','1 ≤ N ≤ 3·10^5; 1 ≤ C[i] ≤ N; có ít nhất hai màu',
 [('5\n1 2 3 2 3','4')], _186, lambda:S1(['2\n1 2','3\n1 2 1','5\n1 2 1 1 1','5\n1 1 1 2 1',NA([1]*50000+[2]+[1]*49999)],lambda:NA([1]*ri(1,8)+[2]+ra(ri(0,8),1,2)),5),
 note='Đề không nói phải in gì khi mọi nhà cùng màu nên bộ kiểm thử luôn có ít nhất hai màu.')
def _187(r):
    r.i();s=0;c=Counter([0]);t=0
    for x in r.w():s+=1 if x=='a' else -1;t+=c[s];c[s]+=1
    return t
P(187,3,'Tổng tiền tố','O(n)','Đổi a thành +1, b thành −1; đoạn cân bằng khi hai tổng tiền tố bằng nhau, đếm số cặp bằng nhau','Tổng tiền tố âm nên phải cộng lệch chỉ số; đáp án cần long long','1 ≤ n ≤ 10^6',
 [('8\nabbababa','13')], _187, lambda:S1(['1\na','2\nab','4\naaaa',J(200000,'ab'*100000)],lambda:(lambda n:J(n,rs(n,'ab')))(ri(3,30)),4,big=lambda:[J(300000,rs(300000,'ab'))]))
def _188(r):
    n=r.i();p=[0]+r.n(n);o=[]
    for i in range(1,n+1):
        x=p[i];c=1
        while x!=i:x=p[x];c+=1
        o.append(c)
    return o
P(188,2,'Hoán vị','O(n) hoặc O(n²)','Theo dấu cuốn sách từ i qua p[i], p[p[i]]… tới khi quay lại i; số bước là độ dài chu trình','p[i] = i cho 1','1 ≤ q ≤ 20; 1 ≤ n ≤ 200; p là hoán vị',
 [('6\n5\n1 2 3 4 5\n3\n2 3 1\n6\n4 6 2 1 5 3\n1\n1\n4\n3 4 1 2\n5\n5 1 2 4 3','1 1 1 1 1\n3 3 3\n2 3 3 2 1 3\n1\n2 2 2 2\n4 4 4 1 4')], multi(_188), lambda:TT(['1\n1','2\n2 1'],lambda:(lambda n:NA(R.sample(range(1,n+1),n)))(ri(1,20)),15,big=lambda:[NA(R.sample(range(1,201),200)) for _ in range(5)]))
def _189(r):
    f={};b=0
    for i,x in enumerate(r.arr()):b=max(b,i-f.setdefault(x,i))
    return b
P(189,2,'Đếm phân phối','O(N)','Nhớ vị trí xuất hiện đầu tiên của mỗi giá trị; với mỗi i cập nhật i − vị trí đầu','Giá trị xuất hiện nhiều hơn hai lần','0 < T ≤ 100; 0 < N ≤ 10^4; 0 < A[i] ≤ 10^4',
 [('2\n6\n1 1 2 2 2 1\n12\n3 2 1 2 1 4 5 8 6 7 4 2','5\n10')], multi(_189), lambda:TT(['2\n1 1','3\n1 2 2','4\n1 1 1 1'],lambda:NA(ra(ri(7,25),1,6)),20,big=lambda:[NA(ra(10000,1,10000)) for _ in range(5)]),
 note='Đề không nói phải in gì khi không có hai phần tử bằng nhau nên bộ kiểm thử luôn có ít nhất một cặp bằng nhau.')
def _190(r):
    a=sorted(r.arr(),reverse=True);return max(i+1 for i in range(len(a)) if a[i]>=i+1)
P(190,2,'Sắp xếp','O(n log n)','Sắp xếp giảm dần, tìm k lớn nhất sao cho phần tử thứ k ≥ k','In cạnh k chứ không in diện tích; n = 1','1 ≤ q ≤ 10; 1 ≤ n ≤ 1000; 1 ≤ a[i] ≤ n',
 [('4\n5\n4 3 1 4 5\n4\n4 4 4 4\n3\n1 1 1\n5\n5 5 1 1 5','3\n4\n1\n3')], multi(_190), lambda:TT(['1\n1','2\n2 1','2\n2 2'],lambda:(lambda n:NA(ra(n,1,n)))(ri(1,20)),10,big=lambda:[NA(ra(1000,1,1000)),NA([1000]*1000)]),
 note='Phần mô tả hỏi "diện tích" nhưng ví dụ in độ dài cạnh; bộ kiểm thử theo ví dụ.')
def _191(r):
    n=r.i();a=r.n(n);p={x:i for i,x in enumerate(r.n(n))};m=-1;c=0
    for x in a:
        if p[x]<m:c+=1
        m=max(m,p[x])
    return c
def _191g(n):
    a=R.sample(range(1,n+1),n);b=a[:]
    for _ in range(ri(0,n)):i=ri(0,n-2);b[i],b[i+1]=b[i+1],b[i]
    return J(n,a,b)
P(191,3,'Mảng','O(n)','Duyệt xe theo thứ tự vào, giữ vị trí ra lớn nhất của các xe trước; xe ra sớm hơn giá trị đó thì đã vượt','Một xe vượt nhiều xe chỉ bị phạt một lần','2 ≤ n ≤ 10^5; a, b là hoán vị',
 [('5\n3 5 2 1 4\n4 3 2 5 1','2'),('7\n5 2 3 6 7 1 4\n2 3 6 7 1 4 5','6'),('2\n1 2\n1 2','0')], _191, lambda:S1(['2\n1 2\n2 1','4\n1 2 3 4\n4 3 2 1'],lambda:_191g(ri(3,12)),5,big=lambda:[_191g(50000),J(50000,R.sample(range(1,50001),50000),R.sample(range(1,50001),50000))]))
def _192(r):
    n,k=r.n(2);q=[]
    for x in r.n(n):
        if x not in q:q=[x]+q[:k-1]
    return f"{len(q)}\n{' '.join(map(str,q))}"
P(192,2,'Hàng đợi','O(n·k)','Mô phỏng danh sách: người đã có thì bỏ qua, chưa có thì xóa cuối nếu đầy rồi thêm vào đầu','k = 1; tin nhắn từ người đang hiển thị không đổi thứ tự','1 ≤ n, k ≤ 200; 1 ≤ d_i ≤ 10^9',
 [('7 2\n1 2 3 2 1 3 2','2\n2 1'),('10 4\n2 3 3 1 1 2 1 2 3 3','3\n1 3 2')], _192, lambda:S1(['1 1\n1000000000','4 1\n1 1 2 1'],lambda:(lambda n:J([n,ri(1,6)],ra(n,1,9)))(ri(3,40)),4,big=lambda:[J([200,50],ra(200,1,80))]))
def _193(r):
    n=r.i();a=r.n(n);d=[y-x for x,y in zip(a,r.n(n))];z=[i for i,x in enumerate(d) if x]
    return yn(not z or (d[z[0]]>0 and all(x==d[z[0]] for x in d[z[0]:z[-1]+1])),'YES','NO')
def _193g(n):
    a=ra(n,1,900);b=a[:];l,h=sorted(ra(2,0,n-1));k=ri(-1,20)
    for i in range(l,h+1):b[i]=max(1,b[i]+k)
    if ri(0,2)==0:b[ri(0,n-1)]+=ri(1,3)
    return J(n,a,b)
P(193,2,'Mảng','O(n)','Tính d[i] = b[i] − a[i]; các phần tử khác 0 phải liền một khối, bằng nhau và dương','a = b là YES; d âm là NO; có số 0 xen giữa khối là NO','1 ≤ T ≤ 20; tổng n ≤ 10^5; 1 ≤ a[i], b[i] ≤ 1000',
 [('4\n6\n3 7 1 4 1 2\n3 7 3 6 3 2\n5\n1 1 1 1 1\n1 2 1 3 1\n2\n42 42\n42 42\n1\n7\n6','YES\nNO\nYES\nNO')], multi(_193), lambda:TT(['1\n1\n1000','3\n1 1 1\n2 1 2','3\n1 1 1\n2 3 2','2\n5 5\n4 4'],lambda:_193g(ri(1,8)),15,big=lambda:[_193g(40000)]))
P(194,1,'Toán cơ bản','O(1)','Mỗi lần tráo tăng khoảng cách tối đa 1, nhưng không vượt n − 1: min(n − 1, |a − b| + x)','x = 0; a > b','1 ≤ T ≤ 100; 2 ≤ n ≤ 100; 0 ≤ x ≤ 100; a ≠ b',
 [('3\n5 1 3 2\n100 33 100 1\n6 0 2 3','2\n99\n1')], multi(lambda r:(lambda n,x,a,b:min(n-1,abs(a-b)+x))(*r.n(4))), lambda:TT(['2 0 1 2','2 100 2 1','100 100 50 51'],lambda:(lambda n:J([n,ri(0,20)]+R.sample(range(1,n+1),2)))(ri(2,100)),40))
def _195(r):
    n,k=r.n(2);o=[i+1 for i,x in enumerate(r.n(n)) if x%2]
    if len(o)<k or (len(o)-k)%2:return 'NO'
    return 'YES\n'+' '.join(map(str,o[:k-1]+[n]))
def _195g(n):return J([n,ri(1,max(1,n//2))],ra(n,1,10**9))
P(195,3,'Tham lam','O(n)','Đếm số lẻ c: cần c ≥ k và c cùng tính chẵn lẻ với k; cắt sau mỗi số lẻ trong k − 1 đoạn đầu, đoạn cuối lấy hết phần còn lại','Điểm cuối luôn là n; k = 1','1 ≤ q ≤ 10^4; tổng n ≤ 10^5; 1 ≤ k ≤ n; 1 ≤ a[i] ≤ 10^9',
 [('3\n5 3\n7 18 3 14 1\n5 4\n1 2 3 4 5\n6 2\n1 2 8 4 10 2','YES\n1 3 5\nNO\nNO')], multi(_195), lambda:TT(['1 1\n1','1 1\n2','3 1\n1 1 1','3 3\n1 1 1','2 1\n1 2'],lambda:_195g(ri(1,10)),40,big=lambda:[_195g(40000)]), checker='oddsplit')
def _196(r):
    m=10**18;c=0
    for x in r.arr()[::-1]:
        c+=x>m;m=min(m,x)
    return c
P(196,2,'Mảng','O(n)','Duyệt từ phải sang trái, giữ giá nhỏ nhất; ngày có giá lớn hơn giá trị đó là ngày xấu','Giá bằng nhau không tính là xấu; ngày cuối luôn không xấu','1 ≤ q ≤ 10^4; tổng n ≤ 10^5; 1 ≤ a[i] ≤ 10^6',
 [('5\n6\n3 9 4 6 7 5\n1\n1000000\n2\n2 1\n10\n31 41 59 26 53 58 97 93 23 84\n7\n3 2 1 2 3 4 5','3\n0\n1\n8\n2')], multi(_196), lambda:TT(['3\n1 1 1','4\n4 3 2 1'],lambda:NA(ra(ri(1,12),1,20)),40,big=lambda:[NA(list(range(40000,0,-1)))]))
P(197,2,'Quan sát','O(n)','b không vượt min + k; hợp lệ khi max − (min + k) ≤ k','max − min = 2k vẫn được','1 ≤ q ≤ 100; 1 ≤ n ≤ 100; 1 ≤ k, a[i] ≤ 10^8',
 [('4\n5 1\n1 1 2 3 1\n4 2\n6 4 8 5\n2 2\n1 6\n3 5\n5 2 5','2\n6\n-1\n7')], multi(lambda r:(lambda n,k:(lambda a:min(a)+k if max(a)-min(a)<=2*k else -1)(r.n(n)))(*r.n(2))), lambda:TT(['1 100000000\n100000000','2 1\n1 3','2 1\n1 4'],lambda:(lambda n:J([n,ri(1,15)],ra(n,1,30)))(ri(1,8)),40))
def _198(r):
    c=[0]*3
    for x in r.arr():c[x%3]+=1
    m=min(c[1],c[2]);return c[0]+m+(c[1]-m)//3+(c[2]-m)//3
P(198,3,'Tham lam','O(n)','Đếm số dư mod 3: ghép dư 1 với dư 2 trước, phần dư ra ghép ba phần tử cùng số dư','Chỉ có dư 1 hoặc chỉ có dư 2','1 ≤ q ≤ 1000; 1 ≤ n ≤ 100; 1 ≤ a[i] ≤ 10^9',
 [('2\n5\n3 1 2 3 1\n7\n1 1 1 1 1 2 2','3\n3')], multi(_198), lambda:TT(['1\n1','3\n2 2 2','2\n1 1','4\n1 1 1 1'],lambda:NA(ra(ri(1,100),1,10**9)),40))
def _199(r):
    n,m=r.n(2);t=r.n(n);o=[]
    for i in range(n):
        s=sum(t[:i+1]);c=0
        for x in sorted(t[:i],reverse=True):
            if s<=m:break
            s-=x;c+=1
        o.append(c)
    return o
def _199g(n):
    m=ri(10,100);return J([n,m],ra(n,1,m))
P(199,3,'Tham lam','O(n² log n)','Với mỗi sinh viên i, nếu tổng thời gian vượt m thì loại dần những người đứng trước có t lớn nhất','Sinh viên đầu luôn là 0; không được loại chính sinh viên i','1 ≤ n, m ≤ 100; 1 ≤ t[i] ≤ m',
 [('7 15\n1 2 3 4 5 6 7','0 0 0 0 0 2 3'),('5 100\n80 40 40 40 60','0 1 1 2 3')], _199, lambda:S1(['1 1\n1','3 5\n5 5 5'],lambda:_199g(ri(2,20)),5,big=lambda:[_199g(100),J([100,100],[1]*100)]))
def _200(r):
    a=sorted(r.arr())
    if a[-1]>=a[-2]+a[-3]:return 'NO'
    a[-1],a[-2]=a[-2],a[-1];return 'YES\n'+' '.join(map(str,a))
P(200,3,'Sắp xếp','O(n log n)','Sắp xếp tăng dần rồi đổi chỗ hai số cuối, để số lớn nhất nằm giữa số lớn nhì và lớn ba','Số lớn nhất bằng đúng tổng hai số lớn kế tiếp là NO; n = 3','1 ≤ q ≤ 100; 2 < n ≤ 10^3',
 [('1\n6\n1 4 5 6 7 8','YES\n1 4 5 6 8 7')], multi(_200), lambda:TT(['3\n1 1 1','3\n2 4 2','4\n1 1 5 5','3\n1000000000 1000000000 1000000000','4\n10 3 4 5'],lambda:NA([ri(1,20) for _ in range(ri(3,8))]),40,big=lambda:[NA(ra(1000,1,10**9)) for _ in range(5)]), checker='circle',
 note='Trang sách không có bảng ví dụ vào/ra; ví dụ ở đây do ứng dụng dựng từ dãy [1, 4, 5, 6, 7, 8] minh họa trong đề. Giới hạn a[i] không được ghi.')
