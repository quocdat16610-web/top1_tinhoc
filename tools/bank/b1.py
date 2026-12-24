from core import *
P(1,1,'Chữ số','O(số chữ số)','Duyệt từng chữ số (hoặc đọc như xâu), gặp 0 thì đổi thành 5','n = 0 phải cho ra 5; n tới 10^12 vượt kiểu int','1 ≤ T ≤ 10^5; 0 ≤ n ≤ 10^12',
 [('2\n1005\n1234','1555\n1234')], multi(lambda r:r.w().replace('0','5')), lambda:TT([0,10,1000000000000,999999999999,5,100],lambda:ri(0,10**ri(1,12)),big=lambda:[ri(0,10**12) for _ in range(20000)]))
P(2,1,'Toán cơ bản','O(1)','Hai mặt đối diện của xúc xắc luôn có tổng bằng 7','Đủ cả 6 giá trị từ 1 đến 6','1 ≤ T ≤ 500; 1 ≤ n ≤ 6',
 [('2\n6\n2','1\n5')], multi(lambda r:7-r.i()), lambda:TT([1,2,3,4,5,6],lambda:ri(1,6),big=lambda:ra(500,1,6)))
P(3,1,'Toán cơ bản','O(1)','Mỗi bệnh nhân sau chờ thêm 10 − X phút so với người trước, nên đáp án là (N−1)·(10−X) nếu dương','X ≥ 10 thì không ai phải chờ (đáp án 0, không được âm); N = 1','1 ≤ T ≤ 500; 1 ≤ N ≤ 100; 0 ≤ X ≤ 30',
 [('5\n4 5\n5 3\n6 5\n7 6\n8 2','15\n28\n25\n24\n56')], multi(lambda r:(lambda n,x:max(0,(n-1)*(10-x)))(r.i(),r.i())), lambda:TT(['1 0','1 30','100 0','100 30','5 10','5 11','2 9'],lambda:J([ri(1,100),ri(0,30)])))
P(4,1,'Bit','O(log N)','Đếm số bit 1 của N rồi xét số đó chẵn hay lẻ','N = 0 có 0 bit 1 nên là even; N vượt 32 bit','1 ≤ T ≤ 500; 0 ≤ N ≤ 10^12',
 [('2\n13\n9','odd\neven')], multi(lambda r:'odd' if bin(r.i()).count('1')%2 else 'even'), lambda:TT([0,1,2,3,10**12,2**39,2**39-1,2**32],lambda:ri(0,10**12)))
P(5,2,'Toán cơ bản','O(1)','Gom mọi câu chuyện về một người (N−1 tin), rồi người đó gửi lại cho N−1 người còn lại','N = 1 không cần gửi tin nào','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5',
 [('1\n2','2')], multi(lambda r:2*(r.i()-1)), lambda:TT([1,2,3,4,100000],lambda:ri(1,10**5)))
P(6,1,'Toán cơ bản','O(1) hoặc O(√N)','N là số tam giác khi 8N + 1 là số chính phương','N = 1; các số ngay trước và sau số tam giác','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^7',
 [('5\n3\n4\n6\n55\n345','1\n0\n1\n1\n0')], multi(lambda r:(lambda n:int(math.isqrt(8*n+1)**2==8*n+1))(r.i())), lambda:TT([1,2,3,9997156,9997155,9997157,10000000],lambda:(lambda k:k*(k+1)//2+ri(0,1))(ri(1,4000))))
P(7,2,'Sắp xếp','O(N log N)','Sắp xếp cả hai dãy rồi ghép con chuột thứ i với tổ thứ i, đáp án là chênh lệch lớn nhất','N = 1; vị trí âm; chuột đã ở đúng tổ (đáp án 0)','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^4; |vị trí| ≤ 10^7',
 [('1\n3\n4 -4 2\n4 0 5','4')], multi(lambda r:(lambda n:max(abs(a-b) for a,b in zip(sorted(r.n(n)),sorted(r.n(n)))))(r.i())),
 lambda:TT(['1\n5\n5','1\n-10000000\n10000000','3\n1 2 3\n3 2 1'],lambda:(lambda n:J(n,R.sample(range(-50,50),n),R.sample(range(-50,50),n)))(ri(1,20)),big=lambda:[J(10000,R.sample(range(-10**7,10**7),10000),R.sample(range(-10**7,10**7),10000)) for _ in range(3)]))
P(8,3,'Trò chơi','O(1)','Người cầm số chẵn luôn trừ 1 để đưa đối thủ về số lẻ; số lẻ chỉ có ước lẻ nên luôn đưa về số chẵn','N = 1 thì Tom thua ngay','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^6',
 [('2\n2\n4','1\n1')], multi(lambda r:1-r.i()%2), lambda:TT([1,2,3,999999,1000000],lambda:ri(1,10**6)))
P(9,1,'Chữ số','O(số chữ số)','Lặp lại việc thay N bằng tổng chữ số cho tới khi còn một chữ số (hoặc dùng số dư khi chia 9)','N là bội của 9 cho ra 9 chứ không phải 0','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^9',
 [('2\n1\n98','1\n8')], multi(lambda r:1+(r.i()-1)%9), lambda:TT([1,9,10,18,999999999,1000000000],lambda:ri(1,10**9)))
P(10,3,'Số học','O(log N)','Công thức Legendre: cộng N/p + N/p² + N/p³ + …','p > N thì đáp án 0; tính N! trực tiếp sẽ tràn số','1 ≤ T ≤ 100; 1 ≤ N ≤ 10^5; 2 ≤ p ≤ 10^5, p nguyên tố',
 [('3\n62 7\n76 2\n3 5','9\n73\n0')], multi(lambda r:(lambda n,p:sum(n//p**k for k in range(1,40)))(r.i(),r.i())), lambda:TT(['1 2','100000 2','100000 99991','99990 99991','25 5'],lambda:J([ri(1,10**5),R.choice([2,3,5,7,11,13,101,997,7919])])))
def _11(r):
    t,q,l=r.n(3); a=b=0
    while l>1:
        if t%l==0: t-=1;a+=1
        elif q%l==0: q-=1;b+=1
        else: l-=1
    return [a,b]
P(11,3,'Mô phỏng','O(L)','Mô phỏng đúng từng lượt: ưu tiên Văn Toàn, rồi Văn Quyết, không ai ghi bàn thì giảm L','L = 1 ngay từ đầu cho ra 0 0','1 ≤ TC ≤ 50; 1 ≤ T, Q, L ≤ 10^5',
 [('2\n4 9 5\n13 10 7','3 2\n0 3')], multi(_11), lambda:TT(['1 1 1','100000 100000 100000','5 5 1','2 2 2','1 1 100000'],lambda:J(ra(3,1,60)),big=lambda:[J(ra(3,1,10**5)) for _ in range(50)]))
P(12,2,'Đếm','O(1) hoặc O(K)','Cố định tổng s = a + b, có ⌊(s−1)/2⌋ cặp a < b; cộng theo s từ 3 đến K','K ≤ 2 cho 0; kết quả vượt 32 bit khi K = 10^5','1 ≤ T ≤ 100; 1 ≤ K ≤ 10^5',
 [('3\n2\n4\n5','0\n2\n4')], multi(lambda r:(r.i()-1)**2//4), lambda:TT([1,2,3,100000,99999],lambda:ri(1,10**5)))
def _13(r):
    n=r.i(); s=''
    while n: n-=1; s='47'[n%2]+s; n//=2
    return s
P(13,3,'Hệ đếm','O(log N)','Xem dãy như hệ đếm hai ký hiệu 4 và 7 bắt đầu từ 1: mỗi bước lấy (N−1) mod 2 rồi N = (N−1)/2','Các mốc 2, 6, 14… nơi số chữ số tăng lên','1 ≤ T ≤ 10^5; 1 ≤ N ≤ 1000',
 [('5\n2\n3\n5\n6\n11','7\n44\n74\n77\n744')], multi(_13), lambda:TT([1,2,3,6,7,14,15,1000,999],lambda:ri(1,1000),big=lambda:ra(20000,1,1000)))
P(14,2,'Quan sát','O(1)','Hai người nhân đôi cùng số lần thì thương không đổi, nên chỉ cần xét N chẵn hay lẻ (lẻ thì X nhân đôi thêm một lần)','N tới 10^9 nên không thể nhân thật; X = Y','1 ≤ T ≤ 100; 1 ≤ X, Y, N ≤ 10^9',
 [('2\n1 2 1\n3 2 3','1\n3')], multi(lambda r:(lambda x,y,n:max(x*(1+n%2),y)//min(x*(1+n%2),y))(*r.n(3))), lambda:TT(['1 1 1','1 1 2','1000000000 1 999999999','1 1000000000 1000000000','1000000000 1000000000 1'],lambda:J([ri(1,100),ri(1,100),ri(1,10**9)])))
P(15,3,'Bù trừ','O(log(ab))','Bù trừ: đếm bội của a cộng bội của b trừ bội của BCNN(a,b), mỗi loại tính ⌊R/x⌋ − ⌊(L−1)/x⌋','a = b; a là ước của b; L = R','1 ≤ T ≤ 100; 1 ≤ L ≤ R ≤ 10^9; 1 ≤ a, b ≤ 10^4',
 [('2\n5 11 4 6\n3 1000 5 9','2\n289')], multi(lambda r:(lambda L,R_,a,b:(lambda f:f(a)+f(b)-f(a*b//math.gcd(a,b)))(lambda x:R_//x-(L-1)//x))(*r.n(4))), lambda:TT(['1 1 1 1','1 1000000000 1 1','1 1000000000 9999 10000','7 7 2 3','1 100 4 8'],lambda:(lambda a,b:J([min(a,b),max(a,b),ri(1,50),ri(1,50)]))(ri(1,10**6),ri(1,10**6))))
def _16(r):
    n,a,b=r.n(3); sw=a>b
    if sw:a,b=b,a
    if a*b>=6*n: x,y=a,b
    else:
        best=None
        for x in range(a,math.isqrt(6*n)+2):
            y=max(b,-(-6*n//x))
            if best is None or x*y<best[0]: best=(x*y,x,y)
        _,x,y=best
    if sw:x,y=y,x
    return f'{x*y}\n{x} {y}'
P(16,4,'Vét cạn','O(√n)','Duyệt một cạnh từ kích thước nhỏ tới khoảng √(6n), cạnh kia lấy tối thiểu để đủ diện tích','Phòng đã đủ rộng thì giữ nguyên; diện tích vượt 32 bit; giữ đúng thứ tự a, b','1 ≤ n, a, b ≤ 10^9',
 [('3 3 5','18\n3 6'),('2 4 4','16\n4 4')], _16, lambda:S1(['1 1 1','1000000000 1 1','1000000000 1000000000 1000000000','1 1000000000 1','5 9 2'],lambda:J([ri(1,10**6),ri(1,2000),ri(1,2000)])), checker='room')
def _17(r):
    a=r.i(); b=1
    while '8' not in str(a+b): b+=1
    return b
P(17,2,'Vét cạn','O(số bước nhỏ)','Tăng dần B từ 1 cho tới khi A + B có chứa chữ số 8 (tối đa vài chục bước)','A đang là số may mắn vẫn phải đi ít nhất 1 tầng; A âm','|A| ≤ 10^9',
 [('179','1'),('-1','9'),('18','10')], _17, lambda:S1([0,8,-8,-9,-18,88,1000000000,-1000000000,7,-88],lambda:ri(-10**9,10**9)))
P(18,2,'Toán cơ bản','O(1)','Cần s ≥ |a| + |b| và phần dư s − |a| − |b| phải chẵn vì đi thừa luôn theo cặp','a hoặc b âm; a = b = 0','−10^9 ≤ a, b ≤ 10^9; 1 ≤ s ≤ 2·10^9',
 [('5 5 11','No'),('10 15 25','Yes'),('0 5 1','No'),('0 0 2','Yes')], lambda r:(lambda a,b,s:yn(s>=abs(a)+abs(b) and (s-a-b)%2==0))(*r.n(3)), lambda:S1(['0 0 1','-5 -5 10','-1000000000 1000000000 2000000000','1000000000 1000000000 1999999999','-3 4 9','0 -1 1'],lambda:J([ri(-9,9),ri(-9,9),ri(1,20)])))
P(19,2,'Toán cơ bản','O(1) hoặc O(N)','Số bước ít nhất là ⌈N/2⌉, làm tròn lên bội của M rồi kiểm tra không vượt quá N','Bội gần nhất vượt N thì in −1','0 < N ≤ 10000; 1 < M ≤ 10',
 [('10 2','6'),('3 5','-1')], lambda r:(lambda n,m:(lambda k:k if k<=n else -1)(-(-((n+1)//2)//m)*m))(*r.n(2)), lambda:S1(['1 2','2 2','10000 10','9999 7','4 4','20 10','21 10'],lambda:J([ri(1,40),ri(2,10)])))
P(20,1,'Hình học','O(1)','Đi chéo tối đa, đáp án là max(|x1−x2|, |y1−y2|)','Điểm đầu trùng điểm cuối; hiệu tới 2·10^9 vượt int','−10^9 ≤ x1, y1, x2, y2 ≤ 10^9',
 [('0 0\n4 5','5'),('3 4\n6 1','3')], lambda r:(lambda a,b,c,d:max(abs(a-c),abs(b-d)))(*r.n(4)), lambda:S1(['0 0\n0 0','-1000000000 -1000000000\n1000000000 1000000000','5 5\n5 -5'],lambda:J(ra(2,-10**9,10**9),ra(2,-10**9,10**9))))
def _21(r):
    k=r.i(); x=19
    while True:
        if sum(map(int,str(x)))==10:
            k-=1
            if k==0:return x
        x+=9
P(21,2,'Vét cạn','O(đáp án)','Duyệt các số tăng dần, đếm số có tổng chữ số bằng 10','K = 10000 cho đáp án hơn 10 triệu, có thể nhảy 9 đơn vị mỗi lần','1 ≤ K ≤ 10000',
 [('1','19'),('2','28')], _21, lambda:S1([9,10,11,100,10000,9999],lambda:ri(1,10000),3))
P(22,2,'Tham lam','O(n)','Mỗi loại cần ⌈w/k⌉ túi, mỗi ngày mang 2 túi nên lấy ⌈tổng túi / 2⌉','w < k vẫn tốn trọn một túi; tổng số túi lẻ','1 ≤ n ≤ 10^5; 1 ≤ k ≤ 10^9; 1 ≤ w_i ≤ 10^4',
 [('3 2\n2 3 4','3'),('5 4\n3 1 8 9 7','5')], lambda r:(lambda n,k:(sum(-(-w//k) for w in r.n(n))+1)//2)(r.i(),r.i()), lambda:S1(['1 1000000000\n1','2 5\n5 5','4 3\n3 3 3 3'],lambda:(lambda n:J([n,ri(3,12)],ra(n,8,20)))(ri(5,12)),big=lambda:[J([100000,7],ra(100000,1,10000))]),
 note='Đề ghi mỗi ngày nhặt "hai túi khác loại" nhưng ví dụ và lời giải trong sách tính tổng số túi chia 2; bộ kiểm thử theo cách tính đó.')
def _23(r):
    H,A,D,h,a,d,ph,pa,pd=r.n(9); best=10**18
    for x in range(max(0,d+1-A),max(0,d+h-A)+1):
        t=-(-h//(A+x-d))
        for y in range(0,max(0,a-D)+1):
            need=max(0,t*max(0,a-D-y)+1-H); best=min(best,x*pa+y*pd+need*ph)
    return best
P(23,4,'Vét cạn','O(100 · 200)','Thử mọi lượng mua thêm công và thủ, tính số giây hạ yêu tinh rồi suy ra máu tối thiểu cần mua','Công hiện tại ≤ thủ yêu tinh thì bắt buộc phải mua thêm công; máu phải lớn hơn hẳn 0','1 ≤ mọi giá trị ≤ 100',
 [('1 2 1\n1 100 1\n1 100 100','99'),('100 100 100\n1 1 1\n1 1 1','0')], _23, lambda:S1(['1 1 1\n100 100 100\n100 1 100','1 1 1\n100 100 100\n1 100 100','50 80 92\n41 51 56\n75 93 12'],lambda:J(ra(3,1,100),ra(3,1,100),ra(3,1,100)),8))
def _24(r):
    a,b=r.n(2);k=0
    while a<=b:a*=3;b*=2;k+=1
    return k
P(24,1,'Mô phỏng','O(số năm)','Nhân ba và nhân đôi mỗi năm tới khi A lớn hơn hẳn B','A = B cần đúng 1 năm; bằng nhau chưa tính là nặng hơn','1 ≤ A ≤ B ≤ 10',
 [('4 7','2'),('4 9','3'),('1 1','1')], _24, lambda:S1(['1 10','10 10','2 3','9 10','1 2']))
P(25,3,'Toán cơ bản','O(1)','Cần Y − 1 lần chép ảnh màu, tạo Y − 1 ảnh đen trắng; phần còn lại phải không âm và chẵn','Y = 0 là không thể; Y = 1 chỉ được khi X = 0 vì chưa có bản đen trắng để chép','0 ≤ X, Y ≤ 10^9',
 [('6 3','Yes'),('4 2','No'),('1000 1001','Yes')], lambda r:(lambda x,y:yn(y>=1 and x>=y-1 and (x-y+1)%2==0 and (y>1 or x==0)))(*r.n(2)), lambda:S1(['0 0','0 1','2 1','1 1','1 0','1000000000 1000000000','1000000000 999999999','3 2','0 2'],lambda:J([ri(0,30),ri(0,10)])))
def _26(r):
    n,k=r.n(2);x=r.n(k)
    return max([x[0],n-x[-1]+1]+[(b-a)//2+1 for a,b in zip(x,x[1:])])
P(26,3,'Mô phỏng','O(n)','Xét ba phần: mép trái, mép phải và khoảng giữa hai vòi kề nhau (tưới từ hai phía)','k = 1; vòi ở luống 1 hoặc n; khoảng cách chẵn và lẻ','1 ≤ T ≤ 100; 1 ≤ n ≤ 200; 1 ≤ k ≤ n; x tăng dần',
 [('3\n5 1\n3\n3 3\n1 2 3\n4 1\n1','3\n1\n4')], multi(_26), lambda:TT(['1 1\n1','200 1\n200','200 2\n1 200','7 2\n2 5','7 2\n2 6'],lambda:(lambda n:(lambda k:J([n,k],sorted(R.sample(range(1,n+1),k))))(ri(1,min(n,5))))(ri(1,200))))
P(27,1,'Toán cơ bản','O(1)','Tính tổng nhu cầu mỗi màu rồi cộng phần thiếu của từng màu','Đang thừa thì phần thiếu là 0; kết quả vượt int','0 ≤ A, B, X, Y, Z ≤ 10^9',
 [('4 3\n2 1 1','2'),('3 9\n1 1 3','1'),('12345678 87654321\n43043751 1000000000 53798715','2147483648')], lambda r:(lambda A,B,x,y,z:max(0,2*x+y-A)+max(0,y+3*z-B))(*r.n(5)), lambda:S1(['0 0\n0 0 0','1000000000 1000000000\n0 0 0','0 0\n1000000000 1000000000 1000000000'],lambda:J(ra(2,0,30),ra(3,0,9))))
def _28(r):
    n,a,b=r.n(3)
    for x in range(n//a+1):
        if (n-x*a)%b==0:return f'YES\n{x} {(n-x*a)//b}'
    return 'NO'
P(28,2,'Vét cạn','O(N/A)','Thử số bút x từ 0, phần tiền còn lại phải chia hết cho B','x = 0 hoặc y = 0 đều hợp lệ','1 ≤ N, A, B ≤ 10^7',
 [('7 2 3','YES\n2 1'),('100 25 10','YES\n0 10'),('15 4 8','NO')], _28, lambda:S1(['1 1 1','1 2 2','10000000 1 10000000','9999999 2 4','10000000 9999999 1','9999991 2 9999989'],lambda:J([ri(1,200),ri(1,30),ri(1,30)])), checker='money')
P(29,1,'Toán cơ bản','O(1)','Lấy N mod 10: nhỏ hơn 5 thì làm tròn xuống, lớn hơn 5 thì làm tròn lên','Tận cùng bằng 5 thì cả hai cách đều đúng; N = 0','0 ≤ N ≤ 10^9',
 [('5','0'),('113','110'),('1000000000','1000000000'),('5432359','5432360')], lambda r:(lambda n:(n+4)//10*10)(r.i()), lambda:S1([0,1,4,6,9,10,999999999,999999995,15],lambda:ri(0,10**9)), checker='round10')
def _30(r):
    n=r.i();t=0;o=[]
    for _ in range(n):
        a,b=r.n(2);s=max(t,a)
        if s<=b:o.append(s);t=s+1
        else:o.append(0)
    return o
P(30,3,'Hàng đợi','O(N)','Giữ thời điểm rảnh tiếp theo của bình nước; học sinh i dùng nước lúc max(rảnh, L) nếu chưa quá R','Người bỏ hàng không làm tốn giây nào; L[i] lớn hơn thời điểm rảnh','1 ≤ T, N ≤ 1000, tổng N ≤ 1000; 1 ≤ L[i] ≤ R[i] ≤ 5000',
 [('2\n2\n1 3\n1 4\n3\n1 5\n1 1\n2 3','1 2\n1 0 2')], multi(_30), lambda:TT(['1\n5000 5000','3\n1 1\n1 1\n1 1','2\n1 1\n10 10'],lambda:(lambda L:J(len(L),*[[x,x+ri(0,5)] for x in L]))(sorted(ra(ri(1,12),1,12))),big=lambda:[(lambda L:J(1000,*[[x,min(5000,x+ri(0,300))] for x in L]))(sorted(ra(1000,1,800)))]))
def _31(r):
    x,h,m=r.n(3);t=h*60+m;y=0
    while '7' not in '%02d%02d'%(t//60,t%60): t=(t-x)%1440;y+=1
    return y
P(31,2,'Mô phỏng','O(1440)','Lùi x phút mỗi lần (theo modulo 1440) cho tới khi giờ hoặc phút chứa chữ số 7','Lùi qua nửa đêm; giờ 07 và 17','1 ≤ x ≤ 60; 00 ≤ hh ≤ 23; 00 ≤ mm ≤ 59',
 [('3\n11 23','2'),('5\n01 07','0')], _31, lambda:S1(['60\n00 00','1\n00 00','60\n06 59','2\n00 06','5\n00 02','10\n23 58'],lambda:'%d\n%02d %02d'%(R.choice([1,3,7,9,11,13,17,60]),ri(0,23),ri(0,59))))
P(32,2,'Vét cạn','O(C/A)','Thử số lần đánh của Bát Giới, phần còn lại phải chia hết cho B','Chỉ một người đánh; C nhỏ hơn cả A và B','1 ≤ A, B ≤ 100; 1 ≤ C ≤ 10000',
 [('4 6 15','No'),('3 2 7','Yes'),('6 11 6','Yes')], lambda r:(lambda a,b,c:yn(any((c-x)%b==0 for x in range(0,c+1,a))))(*r.n(3)), lambda:S1(['1 1 10000','100 100 9999','50 60 7','99 100 9701','7 11 59'],lambda:J([ri(2,20),ri(2,20),ri(1,60)])))
P(33,2,'Toán cơ bản','O(1)','Lấy tổng cả đoạn trừ tổng các bội của 13, đều bằng công thức cấp số cộng','L = 0; L = R là bội của 13; kết quả cần 64 bit','0 ≤ L ≤ R ≤ 10^9',
 [('1 20','197'),('100 200','13954')], lambda r:(lambda f:f(r.i()-1))(lambda l:(lambda g:g(r.i())-g(l))(lambda n:n*(n+1)//2-13*(n//13)*(n//13+1)//2)), lambda:S1(['0 0','13 13','0 1000000000','1000000000 1000000000','26 39'],lambda:J(sorted(ra(2,0,10**6)))))
P(34,2,'Toán cơ bản','O(1)','Trong dãy liên tiếp, số lượng chẵn và lẻ lệch nhau tối đa 1','a = b = 0 không tạo thành dãy nào nên là NO','0 ≤ a, b ≤ 100',
 [('2 3','YES'),('3 1','NO')], lambda r:(lambda a,b:yn(abs(a-b)<=1 and a+b>0,'YES','NO'))(*r.n(2)), lambda:S1(['0 0','0 1','1 0','100 100','100 98','99 100','0 2']))
def _35(r):
    n,p,a,b=r.n(4)
    if a==1 and b==n:return 0
    if a==1:return abs(p-b)+1
    if b==n:return abs(p-a)+1
    return min(abs(p-a),abs(p-b))+b-a+2
P(35,3,'Xét trường hợp','O(1)','Chia trường hợp: không cần đóng, chỉ đóng một bên, hoặc đi tới đầu gần hơn rồi quét sang đầu kia','L = 1 và R = N cho 0; con trỏ nằm ngoài đoạn','1 ≤ N ≤ 100; 1 ≤ P ≤ N; 1 ≤ L ≤ R ≤ N',
 [('6 3 2 4','5'),('6 3 1 3','1'),('5 2 1 5','0')], _35, lambda:S1(['1 1 1 1','100 1 100 100','100 100 1 1','10 1 5 5','10 10 3 4','10 4 3 9'],lambda:(lambda n:J([n,ri(1,n)]+sorted(ra(2,1,n))))(ri(2,100))))
P(36,2,'Tham lam','O(1)','So ba phương án: toàn vé thường, toàn vé đặc biệt, hoặc vé đặc biệt cộng phần dư bằng vé thường','Mua dư vé đặc biệt có thể rẻ hơn; m > n','1 ≤ n, m, a, b ≤ 1000',
 [('6 2 1 2','6'),('5 2 2 3','8')], lambda r:(lambda n,m,a,b:min(n*a,n//m*b+min(b,n%m*a)))(*r.n(4)), lambda:S1(['1 1 1 1','1000 1000 1000 1','1 1000 1000 1','1000 1 1000 1000','10 3 5 1','10 3 5 14'],lambda:J(ra(4,1,20))))
def _37(r):
    n=r.i(); x=4 if n%2==0 else 9
    return [x,n-x]
P(37,2,'Số học','O(1)','n chẵn: 4 và n − 4; n lẻ: 9 và n − 9 (phần còn lại chẵn và lớn hơn 2 nên là hợp số)','n = 12, 13 là các giá trị nhỏ nhất','12 ≤ n ≤ 10^6',
 [('12','4 8'),('15','6 9'),('23','8 15')], _37, lambda:S1([13,14,17,999999,1000000,999983],lambda:ri(12,10**6)), checker='composite2',
 note='Ví dụ thứ tư trong sách in "50000 50000" cho n = 1000000 là lỗi in (đúng phải là 500000 500000) nên đã bỏ khỏi bộ mẫu.')
P(38,2,'Toán cơ bản','O(1)','Nhà lẻ A nằm ở vị trí (A+1)/2, nhà chẵn A nằm ở vị trí (N−A)/2 + 1','A = N ở ngay đầu phố; A = 2 ở cuối','2 ≤ N ≤ 10^5, N chẵn; 1 ≤ A ≤ N',
 [('4 2','2'),('8 5','3')], lambda r:(lambda n,a:(a+1)//2 if a%2 else (n-a)//2+1)(*r.n(2)), lambda:S1(['2 1','2 2','100000 2','100000 99999','100000 100000'],lambda:(lambda n:J([2*n,ri(1,2*n)]))(ri(1,50000))))
def _39(r):
    a,b,c,d=r.n(4)
    if a==c:k=abs(b-d);return [a+k,b,c+k,d]
    if b==d:k=abs(a-c);return [a,b+k,c,d+k]
    if abs(a-c)==abs(b-d):return [a,d,c,b]
    return -1
P(39,3,'Hình học','O(1)','Xét hai điểm cùng hoành độ, cùng tung độ (là cạnh) hoặc |dx| = |dy| (là đường chéo)','Không thỏa trường hợp nào thì in −1','−100 ≤ x1, y1, x2, y2 ≤ 100; |tọa độ in ra| ≤ 1000',
 [('0 0 0 1','1 0 1 1'),('0 0 1 1','0 1 1 0'),('0 0 1 2','-1')], _39, lambda:S1(['-100 -100 100 100','100 -100 -100 100','-100 5 100 5','7 -100 7 100','-100 -100 100 99','5 5 5 4'],lambda:J(ra(4,-3,3))), checker='square')
