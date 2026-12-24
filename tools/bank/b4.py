from core import *
from collections import Counter
from itertools import groupby
def _132(r):
    rl=lambda s:[(k,len(list(g))) for k,g in groupby(s)]
    a,b=rl(r.w()),rl(r.w())
    return yn(len(a)==len(b) and all(x[0]==y[0] and x[1]<=y[1] for x,y in zip(a,b)),'YES','NO')
def _132g(n):
    s=rs(n,'abc');t=''.join(c*R.choice([1,1,2,3]) for c in s)
    if ri(0,2)==0:i=ri(0,len(t)-1);t=(t[:i]+t[i+1:]) or 'z'
    return J(s,t)
P(132,3,'Hai con trỏ','O(|s| + |t|)','Nén hai xâu thành các nhóm ký tự liên tiếp; từng nhóm phải cùng ký tự và nhóm của t dài không kém','t ngắn hơn s; t có thêm nhóm ở cuối','1 ≤ n ≤ 1000; tổng độ dài mỗi loại ≤ 10^5',
 [('4\nhello\nhello\nhello\nhelloo\nhello\nhlllloo\nhello\nhelo','YES\nYES\nNO\nNO')], multi(_132), lambda:TT(['a\na','a\nb','a\naab','ab\na','aa\na','aba\naabaa'],lambda:_132g(ri(1,8)),40,big=lambda:[_132g(20000)]))
P(133,1,'Xâu','O(n)','Đếm số lần xuất hiện mỗi chữ cái, rồi duyệt lại tìm ký tự đầu tiên có số đếm bằng 1','Không có ký tự nào thì in −1; vị trí tính từ 1','1 ≤ q ≤ 100; 1 ≤ |S| ≤ 200',
 [('4\nabcdbc\nabcdefabcde\nababab\na','1\n6\n-1\n1')], multi(lambda r:(lambda s:next((i+1 for i,c in enumerate(s) if s.count(c)==1),-1))(r.w())), lambda:TT(['z','aa','aab','a'*200,'a'*199+'b'],lambda:rs(ri(1,20),'abcdefgh'),40))
def _134(r):
    c=Counter(r.w());h=min(c['L'],c['R']);v=min(c['U'],c['D'])
    if h==0:v=min(v,1)
    if v==0:h=min(h,1)
    if h+v==0:return '0\n'
    return f"{2*(h+v)}\n"+'L'*h+'U'*v+'R'*h+'D'*v
P(134,3,'Xâu','O(n)','Đưa về cặp L–R và U–D bằng nhau rồi đi theo hình chữ nhật; nếu chỉ có một chiều thì chỉ đi được 1 bước và quay lại','Chỉ có L và R thì đáp án tối đa 2; không có cặp nào thì 0','1 ≤ q ≤ 10^4; tổng |s| ≤ 10^5',
 [('6\nLRU\nDURLDRUDRULRDURDDL\nLRUDDLRUDRUL\nLLLLRRRR\nURDUR\nLLL','2\nLR\n14\nRUURDDDDLLLUUR\n12\nULDDDRRRUULL\n2\nLR\n2\nUD\n0\n')], multi(_134), lambda:TT(['L','LR','UUDD','LRUD','LLRRU','UDUDUDL'],lambda:rs(ri(1,15),'LRUD'),40,big=lambda:[rs(30000,'LRUD')]), checker='robot')
def _135(r):
    r.i();o=[c for c in r.w() if int(c)%2]
    return ''.join(o[:2]) if len(o)>1 else -1
def _135g(n):
    s=str(ri(1,9))+rs(n-1,'0123456789');return J(n,s)
P(135,2,'Chữ số','O(N)','Chỉ cần giữ lại hai chữ số lẻ bất kỳ: tổng chẵn và số tận cùng lẻ','Có ít hơn hai chữ số lẻ thì in −1; S = 0','1 ≤ T ≤ 1000; 1 ≤ N ≤ 3000, tổng N ≤ 3000',
 [('4\n4\n1227\n1\n0\n6\n177013\n24\n222373204424185217171912','1227\n-1\n17703\n2237344218521717191')], multi(_135), lambda:TT(['1\n1','2\n11','2\n13','3\n222','3\n102','4\n2010'],lambda:_135g(ri(1,8)),40,big=lambda:[_135g(2000)]), checker='ebne')
P(136,1,'Xâu','O(n)','Đáp án là số chữ số 0 nằm giữa chữ số 1 đầu tiên và chữ số 1 cuối cùng','Không có chữ số 1 nào thì 0','1 ≤ T ≤ 100; 1 ≤ |S| ≤ 100',
 [('3\n010011\n0\n1111000','2\n0\n0')], multi(lambda r:r.w().strip('0').count('0')), lambda:TT(['1','0'*100,'101','1'+'0'*98+'1','00100'],lambda:rs(ri(1,20),'01'),40))
def _137(r):
    a,b,c=r.w(),r.w(),r.w();return yn(all(z in(x,y) for x,y,z in zip(a,b,c)),'YES','NO')
def _137g(n):
    a,b=rs(n,'abc'),rs(n,'abc');c=''.join(R.choice(p) for p in zip(a,b))
    if ri(0,1):i=ri(0,n-1);c=c[:i]+R.choice('abcd')+c[i+1:]
    return J(a,b,c)
P(137,2,'Xâu','O(n)','Tại mỗi vị trí, c[i] phải bằng a[i] hoặc b[i]','a[i] = b[i] nhưng khác c[i] vẫn không được vì bắt buộc tráo','1 ≤ T ≤ 100; 1 ≤ n ≤ 100',
 [('4\naaa\nbbb\nccc\nabc\nbca\nbca\naabb\nbbaa\nbaba\nimi\nmii\niim','NO\nYES\nYES\nNO')], multi(_137), lambda:TT(['a\na\na','a\na\nb','a\nb\na','a\nb\nb'],lambda:_137g(ri(1,12)),40))
def _138(r):
    n,k=r.n(2);s=r.w();p=s[:k];t=(p*(n//k+1))[:n]
    if t<s:p=str(int(p)+1);t=(p*(n//k+1))[:n]
    return f'{n}\n{t}'
def _138g(n,al='0123456789'):return J([n,ri(1,n-1)],R.choice('123456789')+rs(n-1,al))
P(138,4,'Tham lam','O(n)','Lặp k chữ số đầu cho đủ n; nếu kết quả nhỏ hơn x thì tăng phần đầu lên 1 rồi lặp lại','Phần đầu tận cùng bằng 9 phải nhớ; toàn số 9 thì không bao giờ phải tăng','2 ≤ n ≤ 2·10^5; 1 ≤ k < n',
 [('3 2\n353','3\n353'),('4 2\n1234','4\n1313')], _138, lambda:S1(['2 1\n10','2 1\n99','4 2\n1920','5 3\n19920','6 2\n999999','6 2\n899091'],lambda:_138g(ri(3,12)),5,big=lambda:[J([100000,3000],'1'+'9'*99999),_138g(100000)]))
P(139,1,'Xâu','O(tổng độ dài)','Từ dài hơn 10 ký tự thì in chữ đầu + (độ dài − 2) + chữ cuối','Từ có đúng 10 ký tự giữ nguyên; 11 ký tự thì viết tắt','1 ≤ n ≤ 100; 1 ≤ |từ| ≤ 100',
 [('4\nword\nlocalization\ninternationalization\npneumonoultramicroscopicsilicovolcanoconiosis','word\nl10n\ni18n\np43s')], multi(lambda r:(lambda s:s if len(s)<=10 else s[0]+str(len(s)-2)+s[-1])(r.w())), lambda:TT(['a','abcdefghij','abcdefghijk','z'*100],lambda:rs(ri(1,25)),40))
def _140(r):
    r.i();d=[(a,b) for a,b in zip(r.w(),r.w()) if a!=b];return yn(len(d)==2 and d[0]==d[1])
def _140g(n):
    s=list(rs(n,'abc'));t=s[:]
    for i in R.sample(range(n),min(n,R.choice([1,2,2,2,2,3]))):s[i],t[i]=R.choice(['ab','ab','ba','ac'])
    return J(n,''.join(s),''.join(t))
P(140,2,'Xâu','O(n)','Phải có đúng hai vị trí khác nhau và hai cặp ký tự ở đó giống hệt nhau','Chỉ khác một vị trí là No; hai cặp ngược chiều (ab và ba) là No','1 ≤ q ≤ 100; 2 ≤ n ≤ 10^4; s ≠ t',
 [('4\n5\nsouse\nhouhe\n3\ncat\ndog\n2\naa\naz\n3\nabc\nbca','Yes\nNo\nNo\nNo')], multi(_140), lambda:TT(['2\nab\nba','2\naa\nbb','2\nab\nbb','3\naaa\nbbb'],lambda:_140g(ri(2,10)),40,big=lambda:[_140g(10000) for _ in range(4)]))
def _141(r):
    n,k=r.n(2);return ''.join(r.w() for _ in range(n)).count(str(k))
P(141,1,'Mảng','O(n · số chữ số)','Tách từng chữ số của mỗi phần tử và đếm số lần bằng k','k = 0 và phần tử bằng 0 vẫn tính là một lần','1 ≤ T ≤ 100; 1 ≤ n ≤ 100; 0 ≤ k ≤ 9; 0 ≤ A[i] ≤ 1000',
 [('2\n5 1\n11 12 13 14 15\n4 0\n0 10 20 30','6\n4')], multi(_141), lambda:TT(['1 0\n0','1 1\n1000','1 0\n1000','2 9\n999 1'],lambda:(lambda n:J([n,ri(0,9)],ra(n,0,1000)))(ri(1,100)),20))
P(142,1,'Mảng','O(N)','Cộng N/2 phần tử đầu, cộng phần còn lại, rồi nhân hai tổng','N = 1 thì phần trái rỗng nên đáp án 0; N lẻ','1 ≤ T ≤ 100; 1 ≤ N ≤ 1000; 1 ≤ A[i] ≤ 100',
 [('3\n4\n1 2 3 4\n3\n4 5 6\n1\n2','21\n44\n0')], multi(lambda r:(lambda a:sum(a[:len(a)//2])*sum(a[len(a)//2:]))(r.arr())), lambda:TT(['1\n100','2\n1 1',NA([100]*1000)],lambda:NA(ra(ri(1,30),1,100)),20))
def _143(r):
    a=sorted(r.arr());return a[r.i()-1]
def _143g(n,m):return J(n,ra(n,1,m),ri(1,n))
P(143,2,'Sắp xếp','O(N log N)','Sắp xếp tăng dần rồi lấy phần tử thứ K (hoặc dùng nth_element)','Có phần tử trùng nhau; K = 1 và K = N','1 ≤ T ≤ 100; 1 ≤ K ≤ N ≤ 5·10^4; 1 ≤ A[i] ≤ 10^5',
 [('2\n6\n7 10 4 3 20 15\n3\n5\n7 10 4 20 15\n4','7\n15')], multi(_143), lambda:TT(['1\n5\n1','3\n2 2 2\n2','4\n4 3 2 1\n4'],lambda:_143g(ri(1,15),30),20,big=lambda:[_143g(50000,10**5) for _ in range(2)]))
def _144(r):
    a=[i*x for i,x in enumerate(r.arr())];return sum(a[i]>a[j] for i in range(len(a)) for j in range(i+1,len(a)))
P(144,2,'Mảng','O(N²)','Tính trước B[i] = i·A[i] rồi đếm số cặp i < j có B[i] > B[j]','Chỉ số bắt đầu từ 0; N = 1','1 ≤ T ≤ 100; 1 ≤ N ≤ 100; 0 ≤ A[i] ≤ 1000',
 [('2\n7\n5 0 10 2 4 1 6\n4\n8 4 2 1','5\n2')], multi(_144), lambda:TT(['1\n5','2\n1000 1','3\n1 1000 1'],lambda:NA(ra(ri(1,100),0,1000)),20))
def _145(r):
    c=Counter(r.arr());m=[x for x in c if c[x]>=4]
    return [max(m)**2,c[max(m)]//4] if m else -1
P(145,2,'Đếm phân phối','O(N)','Đếm số đoạn theo độ dài; lấy độ dài lớn nhất có ít nhất 4 đoạn, số hình là số đoạn chia 4','Không có độ dài nào đủ 4 đoạn in −1','1 ≤ T ≤ 100; 1 ≤ N ≤ 250; 1 ≤ độ dài ≤ 10^3',
 [('3\n7\n5 3 2 3 6 3 3\n9\n2 2 2 9 2 2 2 2 2\n3\n3 3 3','9 1\n4 2\n-1')], multi(_145), lambda:TT(['1\n1',NA([1000]*4),NA([1000]*250),NA([5]*3+[2]*4)],lambda:NA(ra(ri(1,40),1,8)),30))
P(146,1,'Quan sát','O(N)','Luôn có thể ăn từ hai đầu để chừa lại miếng bất kỳ, nên đáp án là giá trị nhỏ nhất','N = 1','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 1 ≤ độ ngon ≤ 1000',
 [('3\n5\n5 3 1 6 9\n6\n2 6 4 8 1 6\n4\n2 2 2 2','1\n1\n2')], multi(lambda r:min(r.arr())), lambda:TT(['1\n1000','2\n3 2'],lambda:NA(ra(ri(1,20),1,1000)),20,big=lambda:[NA(ra(50000,5,1000)+[4])]))
def _147(r):
    c=[1,0];s=t=0
    for x in r.arr():s^=x&1;t+=c[s];c[s]+=1
    return t
P(147,3,'Tổng tiền tố','O(N)','Đoạn có tổng chẵn khi hai tổng tiền tố cùng tính chẵn lẻ; đếm số cặp tiền tố cùng loại','Toàn số chẵn cho N(N+1)/2','1 ≤ T ≤ 200; 1 ≤ N ≤ 1000; 1 ≤ A[i] ≤ 100',
 [('1\n6\n1 2 2 3 4 1','9')], multi(_147), lambda:TT(['1\n1','1\n2',NA([2]*1000),NA([1]*1000)],lambda:NA(ra(ri(1,30),1,100)),30))
def _148(r):
    a=r.arr();n=len(a);i=a.index(1);return yn(all(a[(i+j)%n]==j+1 for j in range(n)) or all(a[(i-j)%n]==j+1 for j in range(n)),'YES','NO')
def _148g(n):
    a=list(range(1,n+1));k=ri(0,n-1);a=a[k:]+a[:k]
    if ri(0,1):a.reverse()
    if ri(0,2)==0 and n>3:i=ri(0,n-2);a[i],a[i+1]=a[i+1],a[i]
    return NA(a)
P(148,2,'Mảng','O(n)','Tìm vị trí của 1 rồi kiểm tra lần lượt theo một chiều, sau đó theo chiều ngược lại (chỉ số modulo n)','n = 1, 2, 3 luôn là YES','1 ≤ q ≤ 200; 1 ≤ n ≤ 200',
 [('5\n4\n1 2 3 4\n3\n1 3 2\n5\n1 2 3 5 4\n1\n1\n5\n3 2 1 5 4','YES\nYES\nNO\nYES\nYES')], multi(_148), lambda:TT(['2\n2 1','3\n2 3 1','4\n2 4 1 3','4\n1 4 3 2'],lambda:_148g(ri(1,12)),40,big=lambda:[_148g(200) for _ in range(10)]))
P(149,1,'Mảng','O(N · số chữ số)','Tách chữ số từng phần tử, đếm số lần bằng K','Phần tử 0 khi K = 0 tính một lần','1 ≤ T ≤ 100; 1 ≤ N ≤ 1000; 0 ≤ K ≤ 9; 0 ≤ a[i] ≤ 1000',
 [('2\n5 1\n11 12 13 14 15\n4 0\n0 10 20 30','6\n4')], multi(_141), lambda:TT(['1 0\n0','1 5\n555','3 0\n100 1000 0'],lambda:(lambda n:J([n,ri(0,9)],ra(n,0,1000)))(ri(1,50)),20,big=lambda:[J([1000,7],ra(1000,0,1000)) for _ in range(5)]))
P(150,1,'Đếm phân phối','O(N)','Đếm số lượng 0 rồi in từng ấy số 0, sau đó in các số 1','Toàn 0 hoặc toàn 1; N tới 10^6 nên cần xuất nhanh','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^6; 0 ≤ a[i] ≤ 1',
 [('2\n5\n1 0 1 1 0\n10\n1 0 1 1 1 1 1 0 0 0','0 0 1 1 1\n0 0 0 0 1 1 1 1 1 1')], multi(lambda r:sorted(r.arr())), lambda:TT(['1\n0','1\n1','3\n1 1 1','3\n0 0 0'],lambda:NA(ra(ri(1,20),0,1)),20,big=lambda:[NA(ra(100000,0,1))]))
def _151g(n,m):return J(n,ra(n,1,m),ra(n,1,m))
P(151,2,'Sắp xếp','O(N log N)','Sắp một dãy tăng, dãy kia giảm rồi nhân tương ứng (bất đẳng thức hoán vị)','Tổng tới 10^17 nên cần long long','1 ≤ q ≤ 100; 1 ≤ N ≤ 10^5; 1 ≤ a[i], b[i] ≤ 10^6',
 [('2\n3\n3 1 1\n6 5 4\n5\n6 1 9 5 4\n3 4 8 2 4','23\n80')], multi(lambda r:(lambda n:sum(x*y for x,y in zip(sorted(r.n(n)),sorted(r.n(n))[::-1])))(r.i())), lambda:TT(['1\n1000000\n1000000','2\n1 2\n1 2'],lambda:_151g(ri(1,10),20),20,big=lambda:[_151g(50000,10**6)]))
def _152(r):
    a=sorted(r.arr());n=len(a);return 2*(sum(a[(n+1)//2:])-sum(a[:n//2]))
P(152,3,'Sắp xếp','O(N log N)','Xếp xen kẽ nhỏ – lớn: nửa lớn đóng góp +2 lần, nửa nhỏ đóng góp −2 lần, phần tử giữa triệt tiêu','N = 1 cho 0; N lẻ có phần tử giữa','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^4; 1 ≤ a[i] ≤ 10^6',
 [('2\n4\n4 2 1 8\n3\n10 12 15','18\n10')], multi(_152), lambda:TT(['1\n5','2\n1 9','3\n7 7 7'],lambda:NA(ra(ri(1,12),1,30)),20,big=lambda:[NA(ra(10000,1,10**6)) for _ in range(3)]))
P(153,1,'Đếm phân phối','O(N)','Đếm số lượng 0, 1, 2 rồi in lại theo thứ tự','Thiếu một trong ba giá trị','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^6; 0 ≤ a[i] ≤ 2',
 [('2\n5\n0 2 1 2 0\n3\n0 1 0','0 0 1 2 2\n0 0 1')], multi(lambda r:sorted(r.arr())), lambda:TT(['1\n2','2\n2 0','3\n1 1 1'],lambda:NA(ra(ri(1,20),0,2)),20,big=lambda:[NA(ra(100000,0,2))]))
def _154(r):
    m=c=0
    for x in r.arr():
        if x>=m:m=x;c+=1
    return c
P(154,2,'Mảng','O(N)','Giữ chiều cao lớn nhất bên trái; nhà không thấp hơn giá trị đó thì nhận được nắng','Nhà cao bằng nhà trước vẫn nhận nắng; nhà đầu tiên luôn có nắng','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 0 ≤ H[i] ≤ 100',
 [('3\n6\n6 2 8 4 11 13\n5\n2 5 1 8 3\n7\n3 4 1 0 6 2 3','4\n3\n3')], multi(_154), lambda:TT(['1\n1','3\n5 5 5','3\n3 2 1'],lambda:NA(ra(ri(1,15),1,20)),20,big=lambda:[NA(sorted(ra(50000,1,100)))]))
def _155(r):
    a=b=10**18;ok=False
    for x in r.arr():
        if x<=a:a=x
        elif x<=b:b=x
        else:ok=True
    return yn(ok,'YES','NO')
P(155,3,'Mảng','O(N)','Giữ phần tử nhỏ nhất và phần tử thứ hai nhỏ nhất có số nhỏ hơn đứng trước; gặp số lớn hơn cả hai là có bộ ba','Phải tăng nghiêm ngặt; dãy có nhiều số bằng nhau','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 1 ≤ A[i] ≤ 10^6',
 [('2\n5\n1 2 1 1 3\n3\n1 1 3','YES\nNO')], multi(_155), lambda:TT(['1\n1','3\n1 2 3','4\n2 4 1 3','5\n5 1 5 2 5','4\n4 3 2 1'],lambda:NA(ra(ri(1,6),1,6)),40,big=lambda:[NA(list(range(50000,0,-1))),NA(list(range(50000,1,-1))+[2,3])]))
P(156,1,'Sắp xếp','O(N log N)','Tách chẵn và lẻ ra hai dãy, sắp xếp từng dãy rồi in chẵn trước lẻ sau','Không có số chẵn hoặc không có số lẻ; 0 là số chẵn','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 0 ≤ A[i] ≤ 10^5',
 [('2\n7\n12 34 45 9 8 90 3\n5\n0 1 2 3 4','8 12 34 90 3 9 45\n0 2 4 1 3')], multi(lambda r:sorted(r.arr(),key=lambda x:(x%2,x))), lambda:TT(['1\n0','2\n3 1','2\n4 2'],lambda:NA(ra(ri(1,20),0,100)),20,big=lambda:[NA(ra(30000,0,10**5))]))
def _157(r):
    a=r.arr();s=sum(a);l=0
    for i,x in enumerate(a):
        if 2*l+x==s:return i+1
        l+=x
    return -1
def _157g():
    a=ra(ri(1,6),0,9);b=a[:]+[ri(0,9)];s=sum(a)
    while s:x=ri(1,s);b.append(x);s-=x
    if ri(0,2)==0:b[0]+=1
    return NA(b)
P(157,2,'Tổng tiền tố','O(N)','Tính tổng cả dãy, duyệt và giữ tổng bên trái; cân bằng khi trái = tổng − trái − A[i]','N = 1 đáp án 1; có số 0 nên nhiều vị trí, lấy vị trí đầu; tổng vượt 32 bit','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 0 ≤ A[i] ≤ 10^8',
 [('2\n1\n1\n5\n1 3 5 2 2','1\n3')], multi(_157), lambda:TT(['2\n1 2','3\n0 0 0','2\n0 5','3\n5 0 5'],_157g,30,big=lambda:[NA([10**8]*50001)]))
def _158g(n,m,w):
    b=ra(n,1,m);a=[x+ri(w,3) for x in b];R.shuffle(a);return J(n,[max(1,x) for x in a],b)
P(158,2,'Tham lam','O(N log N)','Sắp xếp cả hai đội rồi so từng cặp cùng thứ hạng: của ta phải lớn hơn hẳn','Bằng nhau là không thắng','0 < N ≤ 10^5; 1 ≤ a_i, b_i ≤ 10^9',
 [('5\n2 3 5 4 6\n1 3 2 5 4','Yes'),('5\n2 2 5 4 6\n1 3 2 5 4','No')], lambda r:(lambda n:yn(all(x>y for x,y in zip(sorted(r.n(n)),sorted(r.n(n))))))(r.i()), lambda:S1(['1\n1\n1','1\n2\n1','2\n5 5\n4 5'],lambda:_158g(ri(2,8),20,R.choice([0,1])),6,big=lambda:[_158g(50000,10**9-3,1)]),
 note='Đề viết "tiêu diệt ít nhất một chiến binh" nhưng ví dụ cho thấy mỗi chiến binh phải ghép với một đối thủ riêng.')
P(159,1,'Đếm phân phối','O(n)','Tháp cao nhất là số lần xuất hiện nhiều nhất; số tháp là số giá trị khác nhau','Tất cả bằng nhau: chỉ 1 tháp','1 ≤ n ≤ 1000; 1 ≤ a_i ≤ 1000',
 [('3\n1 2 3','1 3'),('4\n6 5 6 7','2 3')], lambda r:(lambda c:[max(c.values()),len(c)])(Counter(r.arr())), lambda:S1(['1\n1000','3\n5 5 5',NA([1000]*1000)],lambda:NA(ra(ri(1,1000),1,R.choice([5,1000]))),5))
def _160(r):
    n,m=r.n(2);a=sorted(r.n(n));return sum(a[m:])-sum(a[:n-m])
P(160,2,'Sắp xếp','O(n log n)','Sắp xếp rồi lấy tổng n − m số lớn nhất trừ tổng n − m số nhỏ nhất','m = 0 cho 0; m = n − 1 là max − min','1 ≤ T ≤ 10; 0 ≤ m < n ≤ 1000; 1 ≤ a_i ≤ 1000',
 [('1\n5 1\n2 3 5 4 1','4')], multi(_160), lambda:TT(['1 0\n5','3 0\n1 2 3','3 2\n1 5 9'],lambda:(lambda n:J([n,ri(0,n-1)],ra(n,1,1000)))(ri(1,30)),10,big=lambda:[J([1000,400],ra(1000,1,1000))]))
def _161(r):
    d={}
    for j,x in enumerate(r.arr()):
        if -x in d:return [d[-x],j+1]
        d.setdefault(x,j+1)
    return [-1,-1]
P(161,3,'Hai con trỏ','O(N log N)','Lưu vị trí các số đã gặp (map) và tìm −a_j; hoặc sắp xếp rồi dùng hai con trỏ','Số 0 cần hai phần tử khác nhau; không có cặp in −1 −1','1 ≤ N ≤ 10^5; |a_i| ≤ 10^9',
 [('5\n-2 0 1 2 3','1 4'),('5\n-3 0 1 2 4','-1 -1')], _161, lambda:S1(['1\n0','2\n0 0','2\n5 5','2\n-1000000000 1000000000'],lambda:NA(ra(ri(2,8),-12,12)),6,big=lambda:[NA(ra(50000,1,10**9)),NA([-777]+ra(50000,1000,10**9)+[777])]), checker='pairzero')
def _162(r):
    n,t=r.n(2);a=[(r.w(),r.i()) for _ in range(n)];return '\n'.join(x for x,_ in sorted(a,key=lambda p:(-p[1],p[0]))[:t])
def _162g(n,m):return J([n,ri(1,n)],*[f"{rs(ri(1,8),'abcdeABC').capitalize()} {ri(1,m)}" for _ in range(n)])
P(162,2,'Sắp xếp','O(N log N)','Sắp xếp theo điểm giảm dần, bằng điểm thì theo tên tăng dần, in T người đầu','Nhiều người cùng điểm; tên là tiền tố của nhau','1 ≤ T ≤ N ≤ 10^5; 1 ≤ |tên| ≤ 20; 1 ≤ điểm ≤ 10^9',
 [('3 2\nHai 3\nHang 3\nNam 5','Nam\nHai')], _162, lambda:S1(['1 1\nA 1','3 3\nAn 5\nAnh 5\nA 5'],lambda:_162g(ri(2,20),5),4,big=lambda:[_162g(20000,1000)]))
P(163,1,'Đếm phân phối','O(|S|)','Dùng mảng đếm 26 phần tử, in các chữ có số đếm dương theo thứ tự','Chữ không xuất hiện thì không in','1 ≤ |S| ≤ 10^3',
 [('abacbf','a:2\nb:2\nc:1\nf:1')], lambda r:(lambda c:'\n'.join(f'{k}:{c[k]}' for k in sorted(c)))(Counter(r.w())), lambda:S1(['z','zzzz','ba'],lambda:rs(ri(5,1000)),4))
P(164,1,'Đếm phân phối','O(N + max)','Dùng mảng đếm theo giá trị (tới 10^4), in các giá trị xuất hiện theo thứ tự tăng','Giá trị 0; giá trị 10^4 (mảng cần 10001 ô)','1 ≤ N ≤ 10^4; 0 ≤ a_i ≤ 10^4',
 [('5\n1 2 1 2 1','1:3\n2:2')], lambda r:(lambda c:'\n'.join(f'{k}:{c[k]}' for k in sorted(c)))(Counter(r.arr())), lambda:S1(['1\n0','2\n10000 0'],lambda:NA(ra(ri(5,60),0,15)),4,big=lambda:[NA(ra(10000,0,10000))]))
def _165(r):
    b=s=0
    for x in r.arr():s=s+x if x<0 else 0;b=min(b,s)
    return b
P(165,2,'Mảng','O(N)','Cộng dồn các số âm liên tiếp, gặp số không âm thì đặt lại 0; giữ giá trị nhỏ nhất','Không có số âm in 0; số 0 cũng cắt dãy; đoạn âm nằm cuối dãy','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; |A[i]| ≤ 10^6',
 [('2\n5\n-1 0 -2 3 -4\n2\n1 2','-4\n0')], multi(_165), lambda:TT(['1\n0','1\n-1','4\n5 -1 -2 -3'],lambda:NA(ra(ri(1,15),-9,4)),30,big=lambda:[NA([-10**6]*50000)]))
def _166(r):
    o=[];m=-10**18
    for x in r.arr()[::-1]:
        if x>m:o.append(x);m=x
    return o[::-1]
P(166,2,'Mảng','O(N)','Duyệt từ phải sang trái, giữ giá trị lớn nhất; phần tử lớn hơn hẳn nó là lãnh đạo, cuối cùng đảo thứ tự in','Bằng phần tử bên phải thì không phải lãnh đạo; số âm','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; |A[i]| ≤ 10^9',
 [('2\n1\n1\n6\n16 17 4 3 5 2','1\n17 5 2')], multi(_166), lambda:TT(['2\n1 1','3\n3 2 1','3\n1 2 3','2\n-5 -6'],lambda:NA(ra(ri(1,15),-20,20)),20,big=lambda:[NA(sorted(ra(30000,-10**9,10**9),reverse=True))]))
def _167(r):
    a=sorted(r.arr());n=len(a);return [a[n-1-i//2] if i%2==0 else a[i//2] for i in range(n)]
P(167,2,'Sắp xếp','O(N log N)','Sắp xếp rồi dùng hai con trỏ đầu và cuối, lần lượt lấy lớn nhất và nhỏ nhất','N lẻ: phần tử giữa chỉ in một lần','1 ≤ T ≤ 5; 1 ≤ N ≤ 10^5; 1 ≤ A[i] ≤ 10^5, đôi một khác nhau',
 [('2\n2\n1 2\n4\n2 1 4 3','2 1\n4 1 3 2')], multi(_167), lambda:TT(['1\n7','3\n3 1 2'],lambda:NA(R.sample(range(1,100),ri(1,12))),5,big=lambda:[NA(R.sample(range(1,100001),30000))]))
def _168(r):
    k,n=r.n(2);a=sorted(r.n(n));b=a[-1]-a[0]
    for i in range(1,n):b=min(b,max(a[i-1]+k,a[-1]-k)-min(a[0]+k,a[i]-k))
    return b
def _168g(n):
    k=ri(1,30);return J([k,n],ra(n,k,1000))
P(168,4,'Tham lam','O(N log N)','Sắp xếp; các tháp thấp thì tăng K, các tháp cao thì giảm K; thử mọi điểm chia','N = 1 cho 0; tất cả cùng tăng hoặc cùng giảm','1 ≤ T ≤ 100; 1 ≤ N, K ≤ 1000; 1 ≤ A[i] ≤ 1000',
 [('3\n2 4\n1 5 8 10\n3 5\n3 9 12 16 20\n4 6\n100 150 200 250 300 400','5\n11\n292')], multi(_168), lambda:TT(['5 1\n9','5 2\n9 9','3 2\n5 11','10 3\n10 20 30'],lambda:_168g(ri(1,12)),30,big=lambda:[_168g(1000)]),
 note='Đề ghi dòng đầu là "N và K" nhưng ví dụ cho K trước, N sau. Bộ kiểm thử theo ví dụ và luôn có A[i] ≥ K để không phát sinh độ cao âm.')
PR=sieve(10**6)
def _169(r):
    b=(0,0);l=s=0;p=None
    for x in r.arr():
        if p is None or x<=p:l=s=0
        l+=1;s+=x*PR[x];b=max(b,(l,s));p=x
    return b
P(169,3,'Mảng','O(max log log max + N)','Sàng nguyên tố trước; duyệt các đoạn tăng liên tiếp, giữ độ dài lớn nhất rồi tới tổng số nguyên tố lớn nhất','Nhiều đoạn cùng độ dài; đoạn không có số nguyên tố cho tổng 0','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 1 ≤ A[i] ≤ 10^6',
 [('3\n9\n4 2 3 5 1 6 7 8 9\n10\n2 3 5 7 4 1 6 5 4 8\n5\n2 2 2 2 2','5 7\n4 17\n1 2')], multi(_169), lambda:TT(['1\n1','1\n999983','4\n4 6 5 7','4\n1 4 2 3'],lambda:NA(ra(ri(1,15),1,40)),30,big=lambda:[NA(sorted(R.sample(range(1,10**6),30000)))]))
