from core import *
from collections import Counter
def _40(r):
    a=r.arr();s=sum(a)
    return s if s%2==0 else s-min(x for x in a if x%2)
P(40,2,'Tham lam','O(n)','Lấy tổng tất cả; nếu lẻ thì bỏ túi có số lẻ nhỏ nhất','Chỉ có một túi lẻ thì đáp án 0; tổng vượt 32 bit','1 ≤ n ≤ 10^5; 1 ≤ A[i] ≤ 10^9',
 [('3\n1 2 3','6'),('5\n999999999 999999999 999999999 999999999 999999999','3999999996')], _40, lambda:S1(['1\n1','1\n2','2\n1 2','3\n4 6 7'],lambda:NA(ra(ri(1,12),1,50)),big=lambda:[NA(ra(100000,1,10**9))]))
P(41,3,'Tham lam','O(1)','Giá thực của chai thủy tinh là b − c; nếu rẻ hơn hộp giấy thì mua chai tới khi không đủ b, còn lại mua hộp giấy','Phải đủ b tiền trả trước mới mua được chai; số tới 10^18','1 ≤ n, a ≤ 10^18; 1 ≤ c < b ≤ 10^18',
 [('10 11 9 8','2'),('10 5 6 1','2')], lambda r:(lambda n,a,b,c:max(n//a,((n-b)//(b-c)+1)+(n-((n-b)//(b-c)+1)*(b-c))//a if n>=b and b-c<a else 0))(*r.n(4)), lambda:S1(['1 1 2 1','1000000000000000000 1000000000000000000 1000000000000000000 999999999999999999','1000000000000000000 2 10 9','5 10 6 1','20 5 10 1'],lambda:(lambda b:J([ri(1,100),ri(1,15),b,ri(1,b-1)]))(ri(2,20)),8))
P(42,2,'Toán cơ bản','O(1)','Ghép từng cặp (−1+2), (−3+4)… mỗi cặp bằng 1: N chẵn cho N/2, N lẻ cho −(N+1)/2','N tới 10^15 nên không lặp được, cần long long','1 ≤ N ≤ 10^15',
 [('4','2'),('5','-3')], lambda r:(lambda n:n//2 if n%2==0 else -(n+1)//2)(r.i()), lambda:S1([1,2,10**15,10**15-1],lambda:ri(1,10**15)))
def _43(r):
    n,m=r.n(2);b=0;k=0
    for i,x in enumerate(r.n(n)):
        t=-(-x//m)
        if t>=b:b=t;k=i+1
    return k
P(43,2,'Hàng đợi','O(n)','Mỗi em cần ⌈a[i]/m⌉ lượt; người cuối cùng là em có số lượt lớn nhất, nếu bằng nhau lấy em đứng sau','Nhiều em cùng số lượt lớn nhất; n = 1','1 ≤ n, m ≤ 100; 1 ≤ a[i] ≤ 100',
 [('5 2\n1 3 1 4 2','4'),('6 4\n1 1 2 2 3 3','6')], _43, lambda:S1(['1 1\n1','3 100\n1 100 50','4 1\n5 5 3 4'],lambda:(lambda n:J([n,ri(1,10)],ra(n,1,100)))(ri(2,100))))
P(44,1,'Duyệt mảng','O(n)','Trong các can có dung tích là ước của k, chọn can lớn nhất','Can lớn hơn k không dùng được','1 ≤ n, k ≤ 100; 1 ≤ a[i] ≤ 100',
 [('3 6\n2 3 5','2'),('6 7\n1 2 3 4 5 6','7')], lambda r:(lambda n,k:min(k//x for x in r.n(n) if k%x==0))(*r.n(2)), lambda:S1(['1 1\n1','2 100\n100 1','3 97\n1 96 50'],lambda:(lambda n:J([n,ri(1,100)],ra(n-1,1,100)+[1]))(ri(2,20))))
def _45(r):
    n,m=r.n(2);d=0
    while n:d+=1;n-=1;n+=d%m==0
    return d
P(45,2,'Mô phỏng','O(đáp án)','Mô phỏng từng ngày: dùng một bút, ngày là bội của m thì được thêm một bút','Bút mẹ thêm vào buổi tối của đúng ngày vừa hết bút vẫn dùng được hôm sau','1 ≤ n ≤ 100; 2 ≤ m ≤ 100',
 [('2 2','3'),('9 3','13')], _45, lambda:S1(['1 2','100 2','100 100','99 100','1 100'],lambda:J([ri(1,100),ri(2,20)])))
P(46,1,'Toán cơ bản','O(1)','Số tầng sách ⌈tổng/5⌉ cộng số tầng vở ⌈tổng/10⌉ không vượt quá n','Không có sách hoặc không có vở thì không tốn tầng nào','0 ≤ a_i, b_i ≤ 100; 1 ≤ n ≤ 100',
 [('1 1 1\n1 1 1\n4','YES'),('1 1 3\n2 3 4\n2','YES'),('1 0 0\n1 0 0\n1','NO')], lambda r:(lambda a,b,n:yn((sum(a)+4)//5+(sum(b)+9)//10<=n,'YES','NO'))(r.n(3),r.n(3),r.i()), lambda:S1(['0 0 0\n0 0 0\n1','100 100 100\n100 100 100\n90','100 100 100\n100 100 100\n89','5 0 0\n0 0 0\n1','0 0 0\n11 0 0\n1'],lambda:J(ra(3,0,20),ra(3,0,30),ri(5,20))))
P(47,1,'Toán cơ bản','O(1)','Mỗi cặp người bắt tay một lần nên có n(n−1)/2 lượt','n = 1 cho 0','0 < n ≤ 10^4',
 [('4','6')], lambda r:(lambda n:n*(n-1)//2)(r.i()), lambda:S1([1,2,10000],lambda:ri(1,10**4)))
def _48(r):
    n=r.i();o=[f'2 {y} {4+y*y}' for y in range(3,math.isqrt(max(0,n-4))+1) if isp(y) and isp(4+y*y)]
    return '\n'.join(o) or -1
P(48,3,'Số học','O(√N · √N) rất nhỏ','Vì z lẻ nên một trong hai số phải chẵn, suy ra x = 2; chỉ cần duyệt y nguyên tố tới √N','N nhỏ hơn 13 thì in −1','0 < N ≤ 10^9',
 [('30','2 3 13\n2 5 29'),('10','-1')], _48, lambda:S1([1,2,12,13,28,29,5000,1000000000],lambda:ri(1,10**6),4))
P(49,1,'Mô phỏng','O(k)','Cộng dồn N, 10N, 100N… tổng cộng k + 1 số hạng','k = 0 cho chính N; kết quả cần 64 bit','1 ≤ N ≤ 10000; 0 ≤ k ≤ 10',
 [('12\n1','132'),('12\n3','13332')], lambda r:(lambda n,k:sum(n*10**i for i in range(k+1)))(r.i(),r.i()), lambda:S1(['1\n0','10000\n10','9999\n10'],lambda:J(ri(1,10000),ri(0,10))))
P(50,1,'Chữ số','O(1)','Tính tổng bốn chữ số rồi kiểm tra có là số chính phương','Tổng lớn nhất là 36 (số 9999)','n là số nguyên dương có 4 chữ số',
 [('1233','YES'),('5534','NO')], lambda r:(lambda s:yn(math.isqrt(s)**2==s,'YES','NO'))(sum(map(int,r.w()))), lambda:S1([1000,9999,1111,1003,9970,8998],lambda:ri(1000,9999),8))
def _51f(n):
    if n<10:return n
    return n//10+9-(int(str(n)[0])>n%10)
P(51,4,'Đếm','O(log R)','Đếm f(R) − f(L−1): với n ≥ 10, mỗi phần n/10 cho đúng một số thỏa mãn, cộng 9 số một chữ số, trừ 1 nếu chữ số đầu lớn hơn chữ số cuối','L = 1; đoạn chỉ gồm một số','1 ≤ L ≤ R ≤ 10^9',
 [('2 47','12'),('47 1024','98')], lambda r:-_51f(r.i()-1)+_51f(r.i()), lambda:S1(['1 1','1 50','10 10','11 11','1 1000000000','1000000000 1000000000','99 101'],lambda:J(sorted(ra(2,1,10**9)))))
P(52,2,'Trò chơi','O(1)','Người đi trước đặt đĩa vào chính giữa rồi chơi đối xứng, nên thắng khi bàn đặt vừa ít nhất một đĩa','2r đúng bằng cạnh ngắn vẫn đặt được','1 ≤ a, b, r ≤ 100',
 [('5 5 2','First'),('6 7 4','Second')], lambda r:(lambda a,b,c:yn(2*c<=min(a,b),'First','Second'))(*r.n(3)), lambda:S1(['1 1 1','2 2 1','100 1 1','100 100 50','100 99 50'],lambda:J([ri(1,20),ri(1,20),ri(1,8)])))
P(53,2,'Tham lam','O(1)','Cho tất cả điểm 3 được 3n; thiếu bao nhiêu so với 3n thì cần bấy nhiêu bài điểm 2','k ≥ 3n thì đáp án 0','1 ≤ n ≤ 50; 1 ≤ k ≤ 250; 2n ≤ k ≤ 5n',
 [('4 8','4'),('4 10','2'),('1 3','0')], lambda r:(lambda n,k:max(0,3*n-k))(*r.n(2)), lambda:S1(['1 2','50 250','50 100','50 149','1 5'],lambda:(lambda n:J([n,ri(2*n,5*n)]))(ri(1,50))))
def _54(r):
    a=r.i();k=1
    while k*(k+1)//2<a:
        b=8*(a-k*(k+1)//2)+1
        if math.isqrt(b)**2==b:return 'YES'
        k+=1
    return 'NO'
P(54,3,'Vét cạn','O(√A)','Duyệt số tam giác thứ nhất rồi kiểm tra phần còn lại có là số tam giác không','Cả hai số hạng đều phải dương; A = 1 là NO','1 ≤ T ≤ 10; 1 ≤ A ≤ 10^9',
 [('2\n256\n512','YES\nNO')], multi(_54), lambda:TT([1,2,3,4,5,1000000000,999999999],lambda:ri(1,10**9),10))
def _55(r):
    a,b,c=sorted(r.n(3))
    return c+b-a if b-a==c-b else a+c-b if b-a==2*(c-b) else 2*b-a
def _55g():
    s=ri(-200,200);d=ri(1,60);v=[s+i*d for i in range(4)];v.pop(ri(0,3));R.shuffle(v);return J(v)
P(55,3,'Xét trường hợp','O(1)','Sắp xếp ba số, so hai khoảng cách: bằng nhau thì thêm vào cuối, khoảng nào gấp đôi thì chèn vào giữa khoảng đó','Hai khoảng bằng nhau có hai đáp án, lấy số lớn; số âm','|giá trị| < 1000; luôn có đáp án',
 [('4 6 8','10'),('10 1 7','4')], _55, lambda:S1(['-4 -6 -8','1 2 4','4 1 3','-999 -998 -997','0 -10 10'],_55g,8))
def _56g():
    f=lambda:ri(0,10**ri(0,8)-1)*10+ri(1,9)
    a=f();b=f()
    while b==a:b=f()
    return J([a,b])
P(56,1,'Chữ số','O(số chữ số)','Đảo ngược cả hai số rồi in số đảo lớn hơn','So sánh theo giá trị số, không so sánh theo thứ tự từ điển khi độ dài khác nhau','1 ≤ a, b ≤ 10^9; a ≠ b',
 [('734 893','437')], lambda r:max(int(r.w()[::-1]),int(r.w()[::-1])), lambda:S1(['1 2','9 11','19 21','999999999 1','123 1234'],_56g),
 note='Đề không nói rõ có in các số 0 ở đầu sau khi đảo hay không, nên bộ kiểm thử không dùng số tận cùng bằng 0.')
def dsum(n):
    s=0
    for i in range(1,math.isqrt(n)+1):
        if n%i==0:s+=i+(n//i if n//i!=i else 0)
    return s-n
P(57,2,'Ước số','O(√N)','Duyệt i tới √N, cộng cả i và N/i, trừ đi chính N rồi so với N','N = 1; N là số chính phương không được cộng căn hai lần','1 ≤ N ≤ 2·10^9',
 [('12','1'),('28','0')], lambda r:(lambda n:int(dsum(n)>n))(r.i()), lambda:S1([1,2,6,18,36,2000000000,1999999973,496,945],lambda:ri(1,2*10**6)))
def _58(r):
    a,b,c,d=[r.n(2) for _ in range(4)]
    f=lambda p,q,s:(q[0]-p[0])*(s[1]-p[1])-(q[1]-p[1])*(s[0]-p[0])
    v=[f(a,b,d),f(b,c,d),f(c,a,d)]
    return int(not(min(v)<0<max(v)))
def _58g():
    while True:
        a,b,c,d=[ra(2,-8,8) for _ in range(4)]
        if (b[0]-a[0])*(c[1]-a[1])!=(b[1]-a[1])*(c[0]-a[0]):return J(a,b,c,d)
P(58,3,'Hình học','O(1)','Tính ba tích có hướng của D với từng cạnh; D nằm trong khi chúng không trái dấu (hoặc so tổng diện tích)','D nằm trên cạnh hoặc trùng đỉnh vẫn tính là trong; tránh số thực','−10^4 ≤ tọa độ ≤ 10^4',
 [('0 1\n3 0\n-1 -2\n0 0','1')], _58, lambda:S1(['0 0\n4 0\n0 4\n2 2','0 0\n4 0\n0 4\n0 0','0 0\n4 0\n0 4\n3 3','0 0\n4 0\n0 4\n5 0','-10000 -10000\n10000 -10000\n0 10000\n0 9999'],_58g,10))
P(59,1,'Chữ số','O(số chữ số)','Tổng nhỏ nhất khi đổi hết 6 thành 5, lớn nhất khi đổi hết 5 thành 6','Số không chứa 5 hoặc 6','1 ≤ A, B ≤ 10^5',
 [('11 56','66 77'),('16796 58786','74580 85582')], lambda r:(lambda a,b:[int(a.replace('6','5'))+int(b.replace('6','5')),int(a.replace('5','6'))+int(b.replace('5','6'))])(r.w(),r.w()), lambda:S1(['1 1','5 6','100000 100000','55555 66666'],lambda:J(ra(2,1,10**5))))
P(60,1,'Chữ số','O(số chữ số)','Đảo ngược số (hoặc xâu) rồi so sánh với ban đầu','Số một chữ số luôn đối xứng','1 ≤ n ≤ 10^9',
 [('101','YES'),('100','NO')], lambda r:(lambda s:yn(s==s[::-1],'YES','NO'))(r.w()), lambda:S1([1,10,1221,1231,999999999,1000000000,123454321]))
def _61(r):
    a=r.i();b=[a//s for s in range(1,73) if a%s==0 and a//s<=10**8 and sum(map(int,str(a//s)))==s]
    return min(b) if b else -1
P(61,3,'Vét cạn','O(72)','Tổng chữ số của x không quá 72 nên duyệt S từ 1 đến 72, x = a/S rồi kiểm tra S(x) = S','Nhiều nghiệm thì lấy nhỏ nhất; x không vượt 10^8','1 ≤ a ≤ 10^9',
 [('22','11'),('2','-1')], _61, lambda:S1([1,4,10,81,1000000000,100000000,999999999],lambda:(lambda x:x*sum(map(int,str(x))))(ri(1,10**7)),8))
def _62(r):
    a,b,c=r.n(3);n=a+b;t=0
    while n>=c:k=n//c;t+=k;n=n%c+k
    return t
P(62,2,'Mô phỏng','O(log(a+b))','Đổi nhóm c vỏ lấy chai mới, cộng vỏ mới với vỏ dư rồi lặp lại','Vỏ dư của lần trước vẫn được dùng tiếp; a = b = 0','0 ≤ a, b ≤ 1000; 1 < c ≤ 1000',
 [('9 0 3','4'),('5 5 2','9')], _62, lambda:S1(['0 0 2','1000 1000 2','1000 1000 1000','1 0 2','1000 999 1000'],lambda:J([ri(0,1000),ri(0,1000),ri(2,20)])))
P(63,1,'Toán cơ bản','O(n) hoặc O(1)','Tháp bậc i cần i(i+1)/2 khối; tổng là n(n+1)(n+2)/6','n = 10000 cho kết quả vượt 32 bit','1 ≤ n ≤ 10000',
 [('3','10')], lambda r:(lambda n:n*(n+1)*(n+2)//6)(r.i()), lambda:S1([1,2,5,10000,9999],lambda:ri(1,10000),3))
def _64(r):
    c=Counter(r.arr());t=c[4]+c[3]+c[2]//2;o=max(0,c[1]-c[3])
    return t+(o+3)//4 if c[2]%2==0 else t+(o+2+3)//4
P(64,2,'Tham lam','O(n)','Đếm số nhóm mỗi cỡ: 4 đi riêng, 3 ghép với 1, 2 ghép với 2, phần còn lại ghép các nhóm 1','Còn một nhóm 2 thì ghép thêm tối đa hai nhóm 1','1 ≤ n ≤ 10^5; 1 ≤ a_i ≤ 4',
 [('5\n1 2 4 3 3','4'),('8\n2 3 4 4 2 1 3 1','5')], _64, lambda:S1(['1\n1','1\n2','3\n2 1 1','4\n2 1 1 1','5\n1 1 1 1 1','2\n3 3'],lambda:NA(ra(ri(1,30),1,4)),big=lambda:[NA(ra(100000,1,4))]))
def _65(r):
    a,b,c=[float(r.w()) for _ in range(3)];h=math.sqrt(c*c-((b-a)/2)**2)
    return '%.2f'%((a+b)/2*h-3.14*(h/4)**2)
P(65,2,'Hình học','O(1)','Tính đường cao bằng Pythagoras với nửa hiệu hai đáy, lấy diện tích hình thang trừ hình tròn bán kính h/4','Dùng đúng π = 3.14; in 2 chữ số thập phân','a, b, c là số thực dương tạo được hình thang cân',
 [('5 9 4','21.89')], _65, lambda:S1(['4 4 4','1.5 3.5 2.5','10 20 13','3 7.2 5.5'],lambda:(lambda a,d:'%d %d %d'%(a,a+d,d+ri(1,9)))(ri(5,30),ri(0,10))), checker='float2',
 note='Sách không cho giới hạn của a, b, c.')
def _66(r):
    n,a=r.n(2);c=Counter(''.join(map(str,range(a,a+n))));return [c[d] for d in '0123456789']
P(66,1,'Chữ số','O(N · số chữ số)','Duyệt từng trang, tách chữ số và tăng biến đếm tương ứng','Chữ số không xuất hiện vẫn phải in 0','1 ≤ a ≤ N ≤ 10^5',
 [('18 3','2 11 2 2 2 2 2 2 2 2')], _66, lambda:S1(['1 1','100000 100000','100000 1','9 1','10 1'],lambda:J(sorted(ra(2,1,10**5),reverse=True)),3))
P(67,1,'Bit','O(log n)','Tìm lũy thừa của 2 lớn nhất không vượt quá n, phần dư là p','n = 1 cho 0 0; n đúng bằng lũy thừa của 2','1 ≤ n ≤ 10^9',
 [('11','3 3')], lambda r:(lambda n:[n.bit_length()-1,n-(1<<n.bit_length()-1)])(r.i()), lambda:S1([1,2,3,4,536870912,536870911,1000000000],lambda:ri(1,10**9),3))
P(68,1,'Thời gian','O(1)','Đổi ra phút, trừ 45 theo modulo 1440 rồi đổi ngược lại','Qua nửa đêm: 0 30 thành 23 45','0 ≤ h ≤ 23; 0 ≤ m ≤ 59',
 [('0 30','23 45')], lambda r:(lambda t:[t//60,t%60])((r.i()*60+r.i()-45)%1440), lambda:S1(['0 0','0 45','0 44','23 59','10 45','1 0'],lambda:J([ri(0,23),ri(0,59)]),4))
P(69,1,'Tham lam','O(1)','So giá hai chai 1 lít với một chai 2 lít; N lẻ thì thêm một chai 1 lít','N tới 10^12 nên cần 64 bit; N = 1','1 ≤ T ≤ 500; 1 ≤ N ≤ 10^12; 1 ≤ a, b ≤ 1000',
 [('4\n10 1 3\n7 3 2\n1 1000 1\n1000000000000 42 88','10\n9\n1000\n42000000000000')], multi(lambda r:(lambda n,a,b:n//2*min(2*a,b)+n%2*a)(*r.n(3))), lambda:TT(['1 1 1','1000000000000 1000 1000','999999999999 1000 1000','2 5 10'],lambda:J([ri(1,10**12),ri(1,1000),ri(1,1000)])))
P(70,3,'Số học','O(log min(N, M))','Nối các xúc xích thành một thanh, cần M − 1 vết cắt, trong đó gcd(N,M) − 1 vết trùng mối nối: đáp án M − gcd(N, M)','N chia hết cho M thì đáp án 0','1 ≤ N, M ≤ 100',
 [('2 6','4'),('3 4','3'),('6 2','0')], lambda r:(lambda n,m:m-math.gcd(n,m))(*r.n(2)), lambda:S1(['1 1','100 100','1 100','99 100','50 100','60 84'],lambda:J(ra(2,1,100))))
def _71g(n,m):return J(n,R.sample(range(1,m+1),n))
P(71,2,'Tham lam','O(n log n)','Nếu có hai trình độ liên tiếp thì chia theo chẵn/lẻ được 2 nhóm, ngược lại chỉ cần 1 nhóm','n = 1; các số chưa được sắp xếp','1 ≤ T ≤ 100; 1 ≤ n ≤ 10^5; 1 ≤ a[i] ≤ 10^5, đôi một khác nhau',
 [('4\n4\n2 10 1 20\n2\n3 6\n5\n2 3 4 99 100\n1\n42','2\n1\n2\n1')], multi(lambda r:(lambda s:1+any(x+1 in s for x in s))(set(r.arr()))), lambda:TT(['1\n1','2\n100000 99999','3\n1 3 5'],lambda:_71g(ri(1,6),30),big=lambda:[J(50000,list(range(1,100001,2))),J(50000,list(range(1,99999,2))+[100000])]))
P(72,2,'Tham lam','O(1)','Dùng tối đa min(a, S/n) đồng mệnh giá n, phần còn lại phải không quá b','n > S thì chỉ dùng đồng 1; tích a·n vượt 32 bit','1 ≤ q ≤ 10^4; 1 ≤ a, b, n, S ≤ 10^9',
 [('4\n1 2 3 4\n1 2 3 6\n5 2 6 27\n3 3 5 18','YES\nNO\nNO\nYES')], multi(lambda r:(lambda a,b,n,s:yn(s-min(a,s//n)*n<=b,'YES','NO'))(*r.n(4))), lambda:TT(['1 1 1000000000 1','1000000000 1 1000000000 1000000000','1000000000 1 2 1000000000','1 1 1 3'],lambda:J([ri(1,8),ri(1,8),ri(1,9),ri(1,60)]),40))
def _73(r):
    a=r.n(4);s=sum(a)
    return yn(any(2*sum(x for i,x in enumerate(a) if m>>i&1)==s for m in range(16)),'YES','NO')
P(73,2,'Vét cạn','O(2^4)','Tổng phải chẵn và có một nhóm con (1, 2 hoặc 3 gói) bằng nửa tổng','Một gói bằng tổng ba gói còn lại cũng hợp lệ','1 ≤ T ≤ 1000; 1 ≤ a, b, c, d ≤ 100',
 [('2\n1 7 11 5\n7 3 2 5','YES\nNO')], multi(_73), lambda:TT(['1 1 1 3','1 1 1 1','100 100 100 100','3 1 1 1','1 2 3 5','1 1 1 2'],lambda:J(ra(4,1,9)),40))
def _74(r):
    l,h=r.n(2)
    for x in range(l,h+1):
        if len(set(str(x)))==len(str(x)):return x
    return -1
P(74,2,'Vét cạn','O(r − l)','Duyệt từ l tới r, kiểm tra các chữ số có trùng nhau không','Không có số nào thì in −1; l = r','1 ≤ l ≤ r ≤ 10^5',
 [('121 130','123'),('98766 100000','-1')], _74, lambda:S1(['1 1','11 11','11 12','100000 100000','98765 98765','99 101','9877 10000'],lambda:J(sorted(ra(2,1,10**5)))))
def _75(r):
    a,b=r.n(2)
    return [a*10,a*10+1] if a==b else [a*10+9,b*10] if b==a+1 else [9,10] if (a,b)==(9,1) else -1
P(75,3,'Xét trường hợp','O(1)','Chữ số đầu của a + 1 chỉ có thể giữ nguyên, tăng 1, hoặc từ 9 sang 1','d_a = 9 và d_b = 1 vẫn có nghiệm 9 10','1 ≤ d_a, d_b ≤ 9; a, b ≤ 10^9',
 [('4\n1 2\n4 4\n5 7\n6 2','199 200\n412 413\n-1\n-1')], multi(_75), lambda:TT(['9 1','9 9','1 9','1 1','8 9','9 8'],lambda:J(ra(2,1,9)),15)+['81\n'+'\n'.join(f'{a} {b}' for a in range(1,10) for b in range(1,10))], checker='firstdigit')
P(76,1,'Toán cơ bản','O(1)','Tổng số que của đẳng thức đúng là số chẵn không nhỏ hơn 4','n = 2 phải mua thêm 2 que','1 ≤ q ≤ 100; 2 ≤ n ≤ 10^9',
 [('4\n2\n5\n8\n11','2\n1\n0\n1')], multi(lambda r:(lambda n:2 if n==2 else n%2)(r.i())), lambda:TT([2,3,4,1000000000,999999999],lambda:ri(2,10**9)))
P(77,2,'Tham lam','O(1)','Lấy hiệu d = |a − b|: dùng d/5 lần nút 5, phần dư dùng nút 2 rồi nút 1','a = b cho 0','1 ≤ T ≤ 1000; 0 ≤ a, b ≤ 10^9',
 [('3\n4 0\n5 14\n3 9','2\n3\n2')], multi(lambda r:(lambda d:d//5+(0,1,1,2,2)[d%5])(abs(r.i()-r.i()))), lambda:TT(['0 0','0 1000000000','1000000000 1','7 3','5 8'],lambda:J(ra(2,0,60)),40))
P(78,3,'Xét trường hợp','O(1)','Số lớn hơn 3 luôn tăng được vô hạn nên tới được mọi số; 1 chỉ giữ nguyên; 2 và 3 chỉ tới được các số không quá 3','Số đích nhỏ hơn số ban đầu luôn được','1 ≤ T ≤ 10^4; 1 ≤ x, y ≤ 10^9',
 [('7\n2 3\n1 1\n3 6\n6 8\n1 2\n4 1\n31235 6578234','YES\nYES\nNO\nYES\nNO\nYES\nYES')], multi(lambda r:(lambda x,y:yn(x>3 or y<=x or (x==2 and y==3),'YES','NO'))(*r.n(2))), lambda:TT(['1 1000000000','2 2','2 4','3 1','3 4','4 1000000000','1000000000 1'],lambda:J(ra(2,1,6)),30),
 note='Đề viết "biến y thành x" nhưng ví dụ cho thấy phải biến số thứ nhất thành số thứ hai; bộ kiểm thử theo ví dụ.')
P(79,3,'Toán cơ bản','O(1)','Mỗi thao tác giảm tổng đi 3x, nên a + b chia hết cho 3 và số lớn không quá hai lần số nhỏ','a = b = 0 là YES; một số bằng 0 còn số kia khác 0 là NO','1 ≤ T ≤ 100; 0 ≤ a, b ≤ 10^9',
 [('3\n6 9\n1 1\n1 2','YES\nNO\nYES')], multi(lambda r:(lambda a,b:yn((a+b)%3==0 and max(a,b)<=2*min(a,b),'YES','NO'))(*r.n(2))), lambda:TT(['0 0','0 3','3 3','1000000000 500000000','1000000000 499999999','1 5'],lambda:J(ra(2,0,15)),40))
P(80,3,'Tham lam','O(1)','Số tổ bị chặn bởi số tay súng, số chuyên gia và một phần ba tổng số người: lấy giá trị nhỏ nhất','N = 0 vẫn lập được tổ','1 ≤ T ≤ 10^4; 0 ≤ S, B, N ≤ 10^8',
 [('6\n1 1 1\n3 6 0\n0 0 0\n0 1 1\n10 1 10\n4 4 1','1\n3\n0\n0\n1\n3')], multi(lambda r:(lambda s,b,n:min(s,b,(s+b+n)//3))(*r.n(3))), lambda:TT(['100000000 100000000 100000000','100000000 100000000 0','1 1 0','2 1 0','5 4 0'],lambda:J(ra(3,0,20)),40))
def _81(r):
    n,x=r.n(2);d=[r.n(2) for _ in range(n)];m=max(a for a,_ in d);g=max(a-b for a,b in d)
    return 1 if x<=m else -1 if g<=0 else -(-(x-m)//g)+1
def _81g(n,x,v):return J([n,x],*[ra(2,1,v) for _ in range(n)])
P(81,3,'Tham lam','O(n)','Đòn kết liễu là đòn có d lớn nhất; các đòn trước dùng đòn có d − h lớn nhất','x ≤ d lớn nhất chỉ cần 1 đòn; mọi d − h ≤ 0 thì −1','1 ≤ T ≤ 100; 1 ≤ n ≤ 10^5; 1 ≤ x, d, h ≤ 10^9',
 [('3\n3 10\n6 3\n8 2\n1 4\n4 10\n4 1\n3 2\n2 6\n1 100\n2 15\n10 11\n14 100','2\n3\n-1')], multi(_81), lambda:TT(['1 1\n1 1000000000','1 1000000000\n2 1','1 10\n5 5','2 10\n10 100\n1 1'],lambda:_81g(ri(1,5),ri(1,60),12),30,big=lambda:[_81g(20000,10**9,10**6)]))
def _82(r):
    g=0
    for x in r.arr():g=math.gcd(g,x)
    return sum(1 if i*i==g else 2 for i in range(1,math.isqrt(g)+1) if g%i==0)
P(82,3,'Số học','O(n log A + √A)','Ước chung của cả dãy chính là ước của UCLN; đếm ước bằng cách duyệt tới căn bậc hai','UCLN là số chính phương; a_i tới 10^12 nên cần long long','1 ≤ T ≤ 50; 1 ≤ n ≤ 10^5, tổng n ≤ 10^5; 1 ≤ a_i ≤ 10^12',
 [('2\n5\n1 2 3 4 5\n6\n6 90 12 18 30 18','1\n4')], multi(_82), lambda:TT(['1\n1','1\n1000000000000','2\n36 72','1\n999999999989','3\n963761198400 963761198400 963761198400'],lambda:(lambda g:NA([g*ri(1,20) for _ in range(ri(1,6))]))(ri(1,1000)),big=lambda:[NA([720720*ri(1,10**6) for _ in range(30000)])]))
