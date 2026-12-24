from core import *
from collections import Counter
P(83,2,'Quan sát','O(1)','Xấu nhất là mua phải toàn bộ hộp thiếu một loại: có n − min(s, t) hộp như vậy, cộng thêm 1','s = t = n chỉ cần 1 hộp','1 ≤ T ≤ 100; 1 ≤ n ≤ 10^9; 1 ≤ s, t ≤ n; s + t ≥ n',
 [('3\n10 5 7\n10 10 10\n2 1 1','6\n1\n2')], multi(lambda r:(lambda n,s,t:n-min(s,t)+1)(*r.n(3))), lambda:TT(['1 1 1','1000000000 1000000000 1','1000000000 1000000000 1000000000'],lambda:(lambda n:(lambda s:J([n,s,ri(max(1,n-s),n)]))(ri(1,n)))(ri(1,1000))))
P(84,2,'Tham lam','O(1)','Số bánh tối đa là b/2; làm loại đắt hơn trước rồi mới đến loại còn lại','b lẻ hoặc b = 1; hai giá bằng nhau','1 ≤ q ≤ 100; 1 ≤ b, p, f, h, c ≤ 100',
 [('3\n15 2 3\n5 10\n7 5 2\n10 12\n1 100 100\n100 100','40\n34\n0')], multi(lambda r:(lambda b,p,f,h,c:max(min(b//2,p)*h+min(b//2-min(b//2,p),f)*c,min(b//2,f)*c+min(b//2-min(b//2,f),p)*h))(*r.n(5))), lambda:TT(['2 1 1\n3 3','100 100 100\n100 100','100 10 10\n1 2'],lambda:J(ra(3,1,30),ra(2,1,20)),40))
def _85(r):
    n,k=r.n(2);m=(math.isqrt(9+8*(n+k))-3)//2
    return n-m
def _85g(m):
    m=ri(1,m);e=ri(0,m*(m+1)//2);return J([m+e,m*(m+1)//2-e])
P(85,3,'Toán cơ bản','O(1) hoặc O(√(n+k))','Gọi m là số lần đặt kẹo: m(m+1)/2 − (n − m) = k, giải tìm m; đáp án n − m','m(m+1)/2 vượt 32 bit; n = 1','1 ≤ n ≤ 10^9; 0 ≤ k ≤ 10^9; luôn có đáp án',
 [('1 1','0'),('9 11','4'),('5 0','3'),('3 2','1')], _85, lambda:S1(['2 3','2 0'],lambda:_85g(30),5,big=lambda:[_85g(40000) for _ in range(3)]))
def _86(r):
    n,m=r.n(2);k=n//m;c=[m*i%10 for i in range(1,11)]
    return k//10*sum(c)+sum(c[:k%10])
P(86,3,'Chu kỳ','O(1)','Chữ số cuối của các bội của m lặp lại theo chu kỳ 10, tính tổng một chu kỳ rồi cộng phần dư','m > n cho 0; n tới 10^16','1 ≤ q ≤ 1000; 1 ≤ n, m ≤ 10^16',
 [('7\n1 1\n10 1\n100 3\n1024 14\n998244353 1337\n123 144\n1234312817382646 13','1\n45\n153\n294\n3359835\n0\n427262129093995')], multi(_86), lambda:TT(['10000000000000000 1','10000000000000000 10000000000000000','10000000000000000 10','1 2'],lambda:J([ri(1,10**ri(1,16)),ri(1,10**ri(1,5))]),40))
P(87,3,'Tham lam','O(1)','Sắp xếp ba vị trí, giữ con ở giữa, đẩy hai con ngoài ra cho đủ khoảng cách d','Đã đủ xa thì 0; trùng vị trí','1 ≤ q ≤ 1000; 1 ≤ x1, x2, x3, d ≤ 10^9',
 [('4\n5 2 6 3\n3 1 5 6\n8 3 3 2\n2 3 10 4','2\n8\n2\n3')], multi(lambda r:(lambda x,d:max(0,d-x[1]+x[0])+max(0,d-x[2]+x[1]))(sorted(r.n(3)),r.i())), lambda:TT(['1 1 1 1000000000','1 500000000 1000000000 1','5 5 5 1','1000000000 1 1 7'],lambda:J(ra(4,1,20)),40))
P(88,1,'Xét trường hợp','O(1)','Xét x mod 4: dư 0 → "1 A", dư 1 → "0 A", dư 2 → "1 B", dư 3 → "2 A"','Dư 2 tăng 2 thành loại D nên chỉ tăng 1','1 ≤ q ≤ 1000; 30 ≤ x ≤ 100',
 [('2\n33\n98','0 A\n1 B')], multi(lambda r:('1 A','0 A','1 B','2 A')[r.i()%4]), lambda:['71\n'+'\n'.join(map(str,range(30,101)))]+TT([],lambda:ri(30,100)))
def _89(r):
    x,y,z=r.n(3);t=(x+y)//z
    return [t,0 if x//z+y//z==t else z-max(x%z,y%z)]
P(89,3,'Toán cơ bản','O(1)','Tổng quả tối đa là (x+y)/z; nếu mua riêng chưa đạt thì vay z − max(x mod z, y mod z)','Không cần vay thì in 0; số tới 10^18','0 ≤ x, y ≤ 10^18; 1 ≤ z ≤ 10^18',
 [('5 4 3','3 1'),('6 8 2','7 0')], _89, lambda:S1(['0 0 1','1000000000000000000 1000000000000000000 1000000000000000000','999999999999999999 1 1000000000000000000','500000000000000000 500000000000000000 1000000000000000000','5 5 7'],lambda:J(ra(2,0,100)+[ri(1,30)]),6))
def _90(r):
    n=r.i();c=0
    for p,w in((2,1),(3,2),(5,3)):
        while n%p==0:n//=p;c+=w
    return c if n==1 else -1
P(90,3,'Số học','O(log n)','Mỗi thừa số 2 tốn 1, thừa số 3 tốn 2, thừa số 5 tốn 3 thao tác; còn thừa số khác thì không thể','n = 1 cho 0; n tới 10^18','1 ≤ q ≤ 1000; 1 ≤ n ≤ 10^18',
 [('7\n1\n10\n25\n30\n14\n27\n1000000000000000000','0\n4\n6\n6\n-1\n6\n72')], multi(_90), lambda:TT([2,3,5,7,999999999999999999,576460752303423488,1],lambda:2**ri(0,15)*3**ri(0,9)*5**ri(0,7)*R.choice([1,1,1,7]),40))
def _91(r):
    s=r.i()+r.i();c=1
    while not isp(s+c):c+=1
    return c
P(91,2,'Số nguyên tố','O(khoảng cách · √N)','Tăng C từ 1 tới khi A + B + C là số nguyên tố','A + B đã nguyên tố thì C vẫn phải ≥ 1','0 < T ≤ 60; 0 < A, B ≤ 10000',
 [('2\n1 3\n4 3','1\n4')], multi(_91), lambda:TT(['1 1','10000 10000','1 2','15680 3'.replace('15680','9680')],lambda:J(ra(2,1,10**4)),50))
SG=[0]*10001
for i in range(1,10001):
    for j in range(i,10001,i):SG[j]+=i
P(92,2,'Ước số','O(√n · √n)','Duyệt các ước d của n, với mỗi d cộng thêm tổng các ước của d (có thể tính sẵn bằng sàng)','n = 1; số chính phương không cộng căn hai lần','0 < T ≤ 1000; 0 < n ≤ 10000',
 [('2\n54\n10','232\n28')], multi(lambda r:(lambda n:sum(SG[d] for d in range(1,n+1) if n%d==0))(r.i())), lambda:TT([1,2,4,10000,9973,7560],lambda:ri(1,10000),40))
P(93,3,'Tham lam','O(n log n)','Sắp xếp chữ số tăng dần rồi chia luân phiên cho hai số để chữ số nhỏ nằm ở hàng cao','n tới 50 nên mỗi số dài 25 chữ số: vượt 64 bit, phải cộng số lớn; n = 1','0 < T ≤ 100; 0 < n ≤ 50',
 [('2\n6\n6 8 4 5 2 3\n5\n5 3 0 7 4','604\n82')], multi(lambda r:(lambda a:int(''.join(map(str,a[::2])))+int('0'+''.join(map(str,a[1::2]))))(sorted(r.arr()))), lambda:TT(['1\n0','1\n9','3\n0 0 0','2\n0 1',NA([9]*50),NA([0]*49+[1])],lambda:NA(ra(ri(1,50),0,9)),30))
def _94(r):
    s,d=r.n(2)
    if s>9*d:return -1
    o=[]
    for i in range(d):
        x=max(1 if i==0 else 0,s-9*(d-1-i));o.append(x);s-=x
    return ''.join(map(str,o))
P(94,3,'Tham lam','O(d)','Đi từ trái sang phải, mỗi vị trí chọn chữ số nhỏ nhất sao cho phần còn lại vẫn đủ sức chứa tổng','Chữ số đầu phải ≥ 1; s > 9d in −1','0 < T, s ≤ 100; 0 < d ≤ 9',
 [('3\n9 2\n20 3\n63 3','18\n299\n-1')], multi(_94), lambda:TT(['1 1','9 1','10 1','1 9','81 9','82 9','100 9','2 9'],lambda:J([ri(1,60),ri(1,9)]),40))
P(95,2,'Số nguyên tố','O(√N)','Chia thử từ 2 tới √N, đếm số mũ; phần còn lại lớn hơn 1 là thừa số cuối','N là số nguyên tố; còn dư một thừa số lớn sau vòng lặp','0 < T ≤ 100; 0 < N ≤ 10^5',
 [('2\n100\n35','2 2 5 2\n5 1 7 1')], multi(lambda r:(lambda c:sum(([p,c[p]] for p in sorted(c)),[]))(Counter(fac(r.i())))), lambda:TT([2,4,99991,65536,100000,49],lambda:ri(2,10**5),40),
 note='Đề không nói phải in gì khi N = 1 nên bộ kiểm thử không có trường hợp này.')
P(96,2,'Số nguyên tố','O(√n)','Phân tích n ra thừa số nguyên tố theo thứ tự tăng dần (kể cả lặp), lấy phần tử thứ k','k lớn hơn số thừa số in −1; n = 1','0 < T ≤ 100; 0 < n ≤ 10^9; 0 < k ≤ 50',
 [('2\n225 2\n81 5','3\n-1')], multi(lambda r:(lambda f,k:f[k-1] if k<=len(f) else -1)(fac(r.i()),r.i())), lambda:TT(['1 1','2 1','536870912 29','536870912 30','999999937 1','999999937 2'],lambda:J([2**ri(0,5)*3**ri(0,4)*ri(1,2000),ri(1,8)]),30))
P(97,3,'Số nguyên tố','O(√n)','n không nguyên tố và tổng chữ số của n bằng tổng chữ số các thừa số nguyên tố (tính cả lặp)','Số nguyên tố không phải Smith; n = 1 không phải','0 < T ≤ 200; 0 < n ≤ 10^9',
 [('4\n4\n6\n666\n13','1\n0\n1\n0')], multi(lambda r:(lambda n:(lambda f:int(len(f)>1 and sum(map(int,str(n)))==sum(int(c) for p in f for c in str(p))))(fac(n)))(r.i())), lambda:TT([1,2,22,27,58,85,94,121,999999937,1000000000,4937775],lambda:ri(1,2000),50))
P(98,2,'Số nguyên tố','O(√N)','Phân tích N, phải có đúng ba thừa số nguyên tố và đôi một khác nhau','Có thừa số lặp như 60 hoặc 8 thì không phải','0 < T ≤ 100; 0 < N ≤ 10^6',
 [('2\n30\n60','1\n0')], multi(lambda r:(lambda f:int(len(f)==3==len(set(f))))(fac(r.i()))), lambda:TT([1,2,6,8,12,42,210,1000000,999986,105],lambda:ri(1,3000),50))
P(99,2,'Số nguyên tố','O(√n)','Chia hết các thừa số nhỏ; phần còn lại lớn hơn 1 chính là thừa số nguyên tố lớn nhất','n tới 10^10 vượt int; n là số nguyên tố','0 < T ≤ 100; 1 < n ≤ 10^10',
 [('3\n6\n15\n9999999967','3\n5\n9999999967')], multi(lambda r:fac(r.i())[-1]), lambda:TT([2,4,8589934592,10000000000,9999800001,9999999967],lambda:ri(2,10**10),8,reps=3))
SV=sieve(100000);PP=[i for i in range(100001) if SV[i] and str(i)==str(i)[::-1]]
P(100,3,'Sàng nguyên tố','O(N log log N + T)','Sàng nguyên tố tới 10^5, đánh dấu số vừa nguyên tố vừa đối xứng rồi dùng tổng tiền tố','l = r; l = 1','0 < T ≤ 200; 0 < l ≤ r ≤ 10^5',
 [('2\n1 10\n101 200','17\n755')], multi(lambda r:(lambda l,h:sum(p for p in PP if l<=p<=h))(*r.n(2))), lambda:TT(['1 1','2 2','1 100000','11 11','100000 100000'],lambda:J(sorted(ra(2,1,10**5))),40))
def ar(sol,edge,lo,hi,big=100000):
    return lambda:S1([NA(e) for e in edge],lambda:NA(ra(ri(2,15),-20,20)),3,big=lambda:[NA(ra(big,lo,hi))])
P(101,1,'Vòng lặp','O(N)','Cộng dồn từng số vào biến tổng','Tổng tới 10^15 nên cần long long; đọc nhanh khi N lớn','1 ≤ N ≤ 10^6; |a_i| ≤ 10^9',
 [('15\n6 10 9 9 -10 5 2 8 10 8 -8 -4 8 4 1','58')], lambda r:sum(r.arr()), ar(0,[[0],[-5],[10**9]*5,[-10**9]*5],-10**9,10**9))
P(102,1,'Vòng lặp','O(N)','Chỉ cộng các số có số dư khi chia 2 khác 0','Số lẻ âm: a % 2 cho −1 trong C++ nên phải so khác 0','1 ≤ N ≤ 10^6; |a_i| ≤ 10^9',
 [('5\n1 -1 -13 1 -1','-13')], lambda r:sum(x for x in r.arr() if x%2), ar(0,[[2],[-3],[-3,-5,4],[999999999]*4],-10**9,10**9))
P(103,1,'Vòng lặp','O(N)','Giữ giá trị lớn nhất, so sánh với từng số','Tất cả đều âm: không khởi tạo max = 0','1 ≤ N ≤ 10^6; |a_i| ≤ 10^9',
 [('5\n5 1 2 3 4','5')], lambda r:max(r.arr()), ar(0,[[-5],[-7,-3,-9],[10**9,-10**9],[-10**9]],-10**9,10**9))
P(104,2,'Vòng lặp','O(N)','Giữ hai biến lớn nhất và lớn nhì, cập nhật trong một lượt duyệt','Giá trị lớn nhất xuất hiện hai lần thì số lớn nhì bằng nó; toàn số âm','2 ≤ N ≤ 10^6; |a_i| ≤ 10^9',
 [('5\n5 1 2 3 4','4')], lambda r:sorted(r.arr())[-2], ar(0,[[1,1],[5,5,3],[-1,-2],[3,9],[9,3,3],[-10**9,-10**9]],-10**9,10**9))
_H=[0.0]
for i in range(1,1300001):_H.append(_H[-1]+1/(2*i-1))
import bisect
P(105,2,'Vòng lặp','O(đáp án)','Cộng dần 1/(2N−1) cho tới khi tổng không còn nhỏ hơn x','x = 1.0; dùng double; chia số nguyên 1/(2N−1) sẽ ra 0','1 ≤ T ≤ 10; 1.0 ≤ x ≤ 10.0',
 [('1\n1.6','4')], multi(lambda r:bisect.bisect_left(_H,float(r.w()))), lambda:TT(['1.1','2.0','3.0','5.5','7.9'],lambda:'%.1f'%(ri(11,79)/10),10),
 note='Đề hỏi N lớn nhất để T < x, nhưng ví dụ (1.6 → 4) và lời giải trong sách trả về N đầu tiên có T ≥ x. Bộ kiểm thử theo ví dụ.')
def _106(r):
    n=r.i()
    if n%2 or n<4:return -1
    h=n//2;return [a*(h-a) for a in range(1,h//2+1)]
P(106,2,'Vòng lặp','O(N)','N lẻ là không thể; với nửa chu vi h, duyệt cạnh a từ 1 tới h/2, diện tích a(h − a) tăng dần','N = 2 in −1; N = 4 chỉ có hình vuông 1','1 ≤ T ≤ 100; 1 ≤ N ≤ 10000',
 [('3\n5\n2\n10','-1\n-1\n4 6')], multi(_106), lambda:TT([1,2,3,4,6,8,10000],lambda:ri(1,60),20))
P(107,1,'Bù trừ','O(1) hoặc O(N)','Đếm N/3 + N/5 − N/15','Bội của 15 chỉ được đếm một lần; tính cả N','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^7',
 [('3\n3\n5\n10','1\n2\n5')], multi(lambda r:(lambda n:n//3+n//5-n//15)(r.i())), lambda:TT([1,2,15,30,10000000],lambda:ri(1,10**7),40))
P(108,1,'Toán cơ bản','O(1)','Giải x + t = 2(y + t) được t = x − 2y','t âm in −1; t = 0 là hợp lệ','1 ≤ T ≤ 10000; 1 ≤ y; y + 20 ≤ x ≤ 100',
 [('4\n60 40\n71 18\n38 9\n41 4','-1\n35\n20\n33')], multi(lambda r:(lambda t:t if t>=0 else -1)(r.i()-2*r.i())), lambda:TT(['40 20','100 80','21 1','100 50','99 50'],lambda:(lambda y:J([ri(y+20,100),y]))(ri(1,80)),50))
def _109(r):
    x,y=r.n(2);o=[]
    for a in range(min(x,y//5)+1):
        for b in range(min(x-a,(y-5*a)//3)+1):
            c=x-a-b
            if c%3==0 and 5*a+3*b+c//3==y:o.append(f'{a} {b} {c}')
    return '\n'.join([str(len(o))]+o)
P(109,3,'Vét cạn','O(x·y/15) hoặc O(y/5)','Duyệt số trâu đứng và trâu nằm, suy ra số trâu già rồi kiểm tra chia hết cho 3 và đủ cỏ','Không có đáp án thì in 0; T = 100 nên cần giới hạn vòng lặp','1 ≤ T ≤ 100; 1 ≤ x, y ≤ 1000',
 [('1\n100 100','4\n0 25 75\n4 18 78\n8 11 81\n12 4 84')], multi(_109), lambda:TT(['1 1','3 1','1 5','1000 1000','1000 1','7 100'],lambda:J(ra(2,1,200)),15))
def _110(r):
    a,b,k=r.n(3);o=[f'{x} {y}' for x in range(-10,11) for y in range(-10,11) if a*x+b*y==k]
    return '\n'.join([str(len(o))]+o)
P(110,2,'Vét cạn','O(21²)','Duyệt mọi x, y trong [−10, 10] và kiểm tra phương trình','Không có nghiệm in 0; hệ số âm','1 ≤ T ≤ 100; |A|, |B|, |k| ≤ 100',
 [('1\n3 5 3','4\n-9 6\n-4 3\n1 0\n6 -3')], multi(_110), lambda:TT(['1 1 0','2 4 1','-3 5 7','0 5 10','100 -100 0','1 -1 20'],lambda:J([ri(-15,15),R.choice([-1,1])*ri(1,15),ri(-30,30)]),20),
 note='Khi B = 0 đề không nói thứ tự của y nên bộ kiểm thử luôn có B ≠ 0.')
D4=Counter(sum(map(int,str(i))) for i in range(1000,10000))
P(111,1,'Vét cạn','O(9000 + T)','Duyệt các số từ 1000 đến 9999 và đếm theo tổng chữ số (nên tính sẵn một lần)','n = 1 và n = 36 đều chỉ có 1 số','1 ≤ T ≤ 100; 1 ≤ n ≤ 36',
 [('1\n35','4')], multi(lambda r:D4[r.i()]), lambda:['36\n'+'\n'.join(map(str,range(1,37)))]+TT([],lambda:ri(1,36)))
FB=[0,1,1]
while FB[-1]<3*10**9:FB.append(FB[-1]+FB[-2])
P(112,1,'Vòng lặp','O(log n)','Sinh dãy Fibonacci tới khi không nhỏ hơn n rồi so sánh','n = 1 có chỉ số 1; giá trị trung gian vượt 32 bit','1 ≤ T ≤ 100; 1 ≤ n ≤ 2·10^9',
 [('3\n1\n4\n3','1\n-1\n4')], multi(lambda r:(lambda n:FB.index(n) if n in FB else -1)(r.i())), lambda:TT([1,2,1836311903,2000000000,1836311904],lambda:R.choice(FB[1:46])+ri(0,1),30))
def _113(r):
    n=r.i();h=0
    while (h+1)*(h+2)*(h+3)//6<=n:h+=1
    return h
P(113,1,'Vòng lặp','O(∛N)','Trừ dần số khối của từng tầng cho tới khi không đủ','Vừa đủ khối cho tầng cuối (N = 4, 10, 20)','1 ≤ N ≤ 10^4',
 [('1','1'),('25','4')], _113, lambda:S1([2,3,4,5,9,10,20,10000],lambda:ri(1,10000),3))
P(114,2,'Duyệt mảng','O(N)','Tìm tỉ số a/b nhỏ nhất rồi nhân với M','Dùng phép chia số thực; in đủ chữ số thập phân','1 ≤ N ≤ 5000; 1 ≤ M ≤ 100; 1 ≤ a, b ≤ 100',
 [('3 5\n1 2\n3 4\n1 3','1.66666667'),('2 1\n99 100\n98 99','0.98989899')], lambda r:(lambda n,m:'%.8f'%(min(r.i()/r.i() for _ in range(n))*m))(*r.n(2)), lambda:S1(['1 1\n1 1','1 100\n100 1','2 100\n1 100\n1 99'],lambda:(lambda n:J([n,ri(1,100)],*[ra(2,1,100) for _ in range(n)]))(ri(1,20)),4,big=lambda:[J([5000,77],*[ra(2,1,100) for _ in range(5000)])]), checker='float6')
def _115(r):
    n=r.i();c=0
    while n>1:n=n//2 if n%2==0 else 3*n+1;c+=1
    return c
P(115,1,'Vòng lặp','O(số bước)','Mô phỏng đúng hai phép biến đổi và đếm số bước tới khi n = 1','n là lũy thừa của 2','1 < n ≤ 1000',
 [('13','9')], _115, lambda:S1([2,3,27,512,871,1000,703]))
def _116(r):
    n=r.i()
    for a in range(n//5,-1,-1):
        if (n-5*a)%3==0:return a+(n-5*a)//3
    return -1
P(116,2,'Vét cạn','O(N/5)','Ưu tiên túi 5 kg: giảm dần số túi 5 kg tới khi phần dư chia hết cho 3','N = 1, 2, 4, 7 không đong được','0 < N ≤ 5000',
 [('18','4'),('4','-1')], _116, lambda:S1([1,2,3,5,6,7,8,9,11,5000,4999]))
P(117,2,'Ước số','O(√N)','Tìm ước a lớn nhất không vượt √N, chu vi nhỏ nhất là 2(a + N/a)','N nguyên tố thì hình là 1 × N; N chính phương','1 ≤ N ≤ 10^9',
 [('20','18')], lambda r:(lambda n:2*min(a+n//a for a in range(1,math.isqrt(n)+1) if n%a==0))(r.i()), lambda:S1([1,2,36,1000000000,999999937,999950884],lambda:ri(1,10**6),4))
def _118(r):
    n=r.i();a=[r.w() for _ in range(n)];return 1+sum(x!=y for x,y in zip(a,a[1:]))
P(118,1,'Vòng lặp','O(n)','Mỗi khi nam châm sau khác hướng nam châm trước thì mở thêm một nhóm','n = 1 có 1 nhóm; đọc "01" như xâu','1 ≤ n ≤ 10^5',
 [('6\n10\n10\n10\n01\n10\n10','3'),('4\n01\n01\n10\n10','2')], _118, lambda:S1(['1\n01','2\n01\n10','3\n10\n01\n10'],lambda:(lambda n:J(n,*[R.choice(['01','10']) for _ in range(n)]))(ri(2,30)),3,big=lambda:[J(50000,*[R.choice(['01','10']) for _ in range(50000)])]))
P(119,1,'Vòng lặp','O(n)','Vì pha tỉ lệ bằng nhau nên kết quả là trung bình cộng các p_i','In đúng 3 chữ số thập phân; chia số thực','1 ≤ n ≤ 100; 0 ≤ p_i ≤ 100',
 [('3\n50 50 100','66.667'),('4\n0 25 50 75','37.500')], lambda r:(lambda a:'%.3f'%(sum(a)/len(a)))(r.arr()), lambda:S1(['1\n0','1\n100','3\n0 0 1','7\n1 1 1 1 1 1 2'],lambda:NA(ra(ri(1,100),0,100))), checker='float3')
P(120,1,'Vòng lặp','O(n)','Khoảng cách là trị tuyệt đối của số lần trái trừ số lần phải','Về đúng chỗ cũ cho 0; kết quả không âm','1 ≤ n ≤ 100',
 [('3\n1 1 1','3'),('4\n1 1 2 1','2')], lambda r:(lambda a:abs(a.count(1)-a.count(2)))(r.arr()), lambda:S1(['1\n2','2\n1 2','3\n2 2 2'],lambda:NA(ra(ri(1,100),1,2))))
def _121(r):
    s=r.w()
    for k in range(1,len(s)+1):
        if len(s)%k==0 and s[:k]*(len(s)//k)==s:return s[:k]
P(121,2,'Xâu','O(n · số ước)','Thử độ dài k là ước của n từ nhỏ tới lớn, kiểm tra ghép lặp k ký tự đầu có thành S','Xâu một ký tự; phần đầu lặp nhưng độ dài không chia hết (ababa)','1 ≤ |S| ≤ 100',
 [('abababab','ab'),('abc','abc')], _121, lambda:S1(['a','aaaaaa','ababa','aabaab','a'*99+'b'],lambda:rs(ri(1,5),'ab')*ri(1,12),6))
def _122(r):
    k=r.i();c=Counter(r.w())
    return -1 if any(v%k for v in c.values()) else ''.join(x*(v//k) for x,v in sorted(c.items()))*k
def _122g(k,m):
    s=list(rs(m,'abcde')*k);R.shuffle(s);return J(k,''.join(s))
P(122,2,'Xâu','O(n)','Mỗi ký tự phải xuất hiện số lần chia hết cho k; ghép 1/k số ký tự rồi lặp k lần','k = 1; k lớn hơn độ dài xâu','1 ≤ k ≤ 10^3; 1 ≤ |s| ≤ 10^4',
 [('2\naabb','abab'),('2\nabaa','-1')], _122, lambda:S1(['1\na','1000\na','3\naabbaaccc','2\nab'],lambda:_122g(ri(1,5),ri(1,8)),4,big=lambda:[_122g(10,1000)]), checker='kstring')
P(123,1,'Xâu','O(n²)','Với mỗi i in S[i..] nối với S[..i−1]','Xâu một ký tự chỉ in một dòng','1 ≤ |S| ≤ 100',
 [('abC1','abC1\nbC1a\nC1ab\n1abC')], lambda r:(lambda s:'\n'.join(s[i:]+s[:i] for i in range(len(s))))(r.w()), lambda:S1(['a','AA','Z9z'],lambda:rs(ri(2,100),'abcXYZ019'),3))
def _124(r):
    x,y=r.w(),r.w();n=len(x);return [i+1 for i in range(n) if all(x[(i+j)%n]==c for j,c in enumerate(y))]
def _124g():
    x=rs(ri(3,60),'AB');i=ri(0,len(x)-1);return J(x,(x+x)[i:i+ri(1,3)])
P(124,2,'Xâu','O(|X|·|Y|)','Với mỗi vị trí bắt đầu, so khớp từng ký tự với chỉ số lấy modulo |X|','Y nằm vắt qua cuối xâu; các lần xuất hiện chồng lên nhau','1 ≤ |X|, |Y| ≤ 100',
 [('ABCCABC\nCAB','4 7')], _124, lambda:S1(['A\nA','AAAA\nAA','ABC\nCA','ABAB\nBA'],_124g,6),
 note='Đề không nói phải in gì khi Y không xuất hiện nên bộ kiểm thử luôn có ít nhất một vị trí.')
def _125(r):
    n=r.i();s=r.w();b=1
    for i in range(n):
        for a,c in((i,i),(i,i+1)):
            while a>=0 and c<n and s[a]==s[c]:a-=1;c+=1
            b=max(b,c-a-1)
    return b
def _125g(n,al):return J(n,rs(n,al))
P(125,3,'Xâu','O(n²)','Mở rộng từ mỗi tâm (cả tâm lẻ và tâm chẵn) để tìm đoạn đối xứng dài nhất','Palindrome độ dài chẵn; cả xâu là palindrome','1 ≤ n ≤ 1000',
 [('18\nIKACOBEGIGEBOCAHTM','13'),('19\nIKACOBEGIGEMHBEGIGE','5')], _125, lambda:S1(['1\nA','2\nAB','2\nAA','4\nABBA',J(1000,'A'*1000)],lambda:_125g(ri(3,30),'AB'),4,big=lambda:[_125g(1000,'AB')]))
def _126(r):
    a,b=r.w(),r.w()
    for _ in range(r.i()-1):a,b=b,b+a
    return a
P(126,2,'Xâu','O(độ dài kết quả)','Lặp ghép F(i) = F(i−1) + F(i−2), chú ý thứ tự ghép','n = 1 và n = 2','n nguyên dương (sách không ghi giới hạn)',
 [('A B\n6','BABBABAB')], _126, lambda:S1(['A B\n1','A B\n2','x y\n3','a a\n10','P Q\n20']),
 note='Sách không cho giới hạn n; bộ kiểm thử dùng n ≤ 20.')
P(127,1,'Xâu','O(n)','Câu lệnh chứa dấu + thì tăng, ngược lại giảm','Kết quả có thể âm','0 < n ≤ 150',
 [('4\nX++\n--X\nX++\n++X','2')], lambda r:sum(1 if '+' in r.w() else -1 for _ in range(r.i())), lambda:S1(['1\n--X','2\nX--\nX++'],lambda:(lambda n:J(n,*[R.choice(['X++','++X','X--','--X']) for _ in range(n)]))(ri(1,150)),4))
def _128(r):
    s=r.w();n=len(s);c=0;u=l=d=-1
    for j,x in enumerate(s):
        if x.isdigit():d=j
        elif x.isupper():u=j
        else:l=j
        c+=max(0,min(u,l,d,j-5)+1)
    return c
P(128,3,'Xâu','O(n) hoặc O(n²)','Với mỗi vị trí cuối j, nhớ vị trí gần nhất của chữ hoa, chữ thường, chữ số; mọi i không quá min của chúng và j − 5 đều hợp lệ','Độ dài nhỏ hơn 6; thiếu một loại ký tự','1 ≤ |S| ≤ 1000',
 [('abc3456789PQ','6'),('abc123','0')], _128, lambda:S1(['a','a1B2C3','aB1','aaaaaaB1','A1b'*300],lambda:rs(ri(6,60),'abcABC012'),4,big=lambda:[rs(1000,'aaaaaaaaaaaaaaaaaaaaaaaaaB1')]))
def _129(r):
    n,a,b,c=r.n(4);s=r.w();w={'S':a,'R':b,'P':c};g={'S':'R','R':'P','P':'S'};o=[]
    for x in s:
        if w[x]:w[x]-=1;o.append(g[x])
        else:o.append('')
    if sum(map(bool,o))<(n+1)//2:return 'NO'
    left=[g[x] for x in 'SRP' for _ in range(w[x])]
    return 'YES\n'+''.join(x or left.pop() for x in o)
def _129g(n):
    a=ri(0,n);b=ri(0,n-a);return J([n,a,b,n-a-b],rs(n,'RPS'))
P(129,3,'Tham lam','O(n)','Mỗi ván cố dùng thế tay thắng nếu còn lượt; đếm số ván thắng, vị trí còn lại điền phần dư','n lẻ: cần ⌈n/2⌉ ván; phải dùng đúng a, b, c lượt','1 ≤ T ≤ 100; 1 ≤ n ≤ 100; a + b + c = n',
 [('2\n3 1 1 1\nRPS\n3 3 0 0\nRPS','YES\nPSR\nNO')], multi(_129), lambda:TT(['1 1 0 0\nS','1 1 0 0\nR','2 1 1 0\nRR','2 2 0 0\nSR'],lambda:_129g(ri(1,12)),40), checker='rps')
def _130(r):
    n,k=r.n(2);s=list(r.w())
    if n==1:return '0' if k else s[0]
    for i in range(n):
        if k==0:break
        t='1' if i==0 else '0'
        if s[i]!=t:s[i]=t;k-=1
    return ''.join(s)
def _130g(n):return J([n,ri(0,n)],str(ri(1,9))+rs(n-1,'0123456789') if n>1 else str(ri(1,9)))
P(130,2,'Tham lam','O(n)','Từ trái sang phải: chữ số đầu đổi thành 1, các chữ số sau đổi thành 0, chỉ tốn lượt khi thực sự thay đổi','n = 1 và k ≥ 1 cho 0; chữ số đã là 0 thì không tốn lượt','1 ≤ T ≤ 100; 1 ≤ n ≤ 2·10^5; 0 ≤ k ≤ n',
 [('3\n5 3\n51528\n3 2\n102\n1 1\n1','10028\n100\n0')], multi(_130), lambda:TT(['1 0\n7','1 1\n9','2 1\n19','3 0\n999','4 1\n1000'],lambda:_130g(ri(1,9)),30,big=lambda:[_130g(100000)]))
P(131,2,'Xâu','O(n)','Nếu số lượng 0 và 1 khác nhau thì không cần cắt (1), bằng nhau thì cắt làm 2 là đủ','Xâu "01" cho 2','1 ≤ q ≤ 100; 1 ≤ |s| ≤ 100',
 [('2\n110010\n100','2\n1')], multi(lambda r:(lambda s:1+(s.count('0')*2==len(s)))(r.w())), lambda:TT(['0','1','01','0000','1'*100,'01'*50],lambda:rs(ri(1,12),'01'),40))
