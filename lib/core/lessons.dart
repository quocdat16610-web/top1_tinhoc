class Quiz {
  const Quiz(this.q, this.options, this.answer, this.why);
  final String q, why;
  final List<String> options;
  final int answer;
}

class Lesson {
  const Lesson(this.id, this.title, this.body, this.code, this.quiz, this.tags);
  final String id, title, body, code;
  final List<Quiz> quiz;

  /// Nhãn bài tập liên quan trong kho.
  final List<String> tags;
}

/// 13 bài học, mỗi ngày một bài. Nội dung tự soạn, không chép từ sách.
const lessons = <Lesson>[
  Lesson('L01', 'Độ phức tạp và kiểu dữ liệu',
    'Trước khi viết mã, hãy ước lượng số phép tính. Máy chấm chạy khoảng 10^8 phép đơn giản mỗi giây.\n\n'
    '• n ≤ 20: thử mọi tập con O(2^n)\n• n ≤ 500: O(n³)\n• n ≤ 5 000: O(n²)\n• n ≤ 10^6: O(n) hoặc O(n log n)\n• n tới 10^18: O(log n) hoặc công thức\n\n'
    'int chứa tới khoảng 2,1·10^9, long long tới khoảng 9,2·10^18. Phép nhân hai số int vẫn được tính bằng int, nên phải ép kiểu TRƯỚC khi nhân.\n\n'
    'Đọc dữ liệu lớn bằng cin cần tắt đồng bộ với stdio và không dùng endl trong vòng lặp.',
    'ios::sync_with_stdio(false);\ncin.tie(nullptr);\n\nint a = 100000, b = 100000;\nlong long sai  = a * b;      // tràn số\nlong long dung = 1LL * a * b; // đúng',
    [
      Quiz('n = 10^5, thời gian 1 giây. Cách nào chắc chắn quá chậm?', ['O(n)', 'O(n log n)', 'O(n²)', 'O(√n)'], 2, 'n² = 10^10 phép tính, gấp khoảng 100 lần mức cho phép.'),
      Quiz('int a = 10^5, b = 10^5; long long c = a * b; Kết quả?', ['Đúng 10^10', 'Tràn số', 'Lỗi biên dịch', 'Luôn bằng 0'], 1, 'a * b được tính bằng int rồi mới gán, nên đã tràn trước khi thành long long.'),
      Quiz('Hai vòng lặp lồng nhau: i từ 1 tới n, j từ 1 tới n với bước nhảy i. Tổng số bước cỡ?', ['O(n)', 'O(n log n)', 'O(n²)', 'O(n√n)'], 1, 'Tổng n/1 + n/2 + … + n/n xấp xỉ n·ln n (tổng điều hòa).'),
      Quiz('Vì sao tránh endl khi in 10^6 dòng?', ['endl in sai', 'endl xả bộ đệm mỗi lần nên rất chậm', 'endl tốn bộ nhớ', 'endl không có trong C++17'], 1, 'Dùng \'\\n\' để chỉ xuống dòng mà không xả bộ đệm.'),
      Quiz('Kết quả có thể tới 10^18 thì chọn kiểu nào?', ['int', 'float', 'long long', 'short'], 2, 'long long chứa tới khoảng 9,2·10^18; float chỉ chính xác khoảng 7 chữ số.'),
    ], ['Toán cơ bản', 'Vòng lặp']),
  Lesson('L02', 'Xử lý chữ số và số học cơ bản',
    'Tách chữ số: n % 10 lấy chữ số cuối, n / 10 bỏ chữ số cuối. Lặp cho tới khi n = 0; nhớ xử lý riêng n = 0.\n\n'
    'Chia làm tròn lên với số nguyên dương: (a + b − 1) / b. Không dùng ceil trên số thực vì có thể sai số.\n\n'
    'Trong C++, phần dư của số âm mang dấu âm: −7 % 3 = −1. Muốn dư không âm: ((a % m) + m) % m.\n\n'
    'ƯCLN bằng thuật toán Euclid chạy O(log). BCNN(a, b) = a / ƯCLN(a, b) · b, chia trước rồi nhân để đỡ tràn.',
    'int tongChuSo(long long n) {\n  int s = 0;\n  while (n > 0) { s += n % 10; n /= 10; }\n  return s;\n}\n\nlong long ucln(long long a, long long b) {\n  return b == 0 ? a : ucln(b, a % b);\n}',
    [
      Quiz('−7 % 3 trong C++ bằng?', ['2', '−1', '1', '−2'], 1, 'C++ làm tròn thương về 0: −7 / 3 = −2, dư −1.'),
      Quiz('Kiểm tra số lẻ nào đúng cho cả số âm?', ['a % 2 == 1', 'a % 2 != 0', 'a / 2 == 1', 'a % 2 > 0'], 1, 'Số lẻ âm cho a % 2 = −1, nên so sánh khác 0.'),
      Quiz('Cần bao nhiêu xe 40 chỗ để chở 121 người?', ['121 / 40', '(121 + 39) / 40', '121 / 40 + 121 % 40', '(121 + 40) / 40 + 1'], 1, 'Chia làm tròn lên: (121 + 40 − 1) / 40 = 4.'),
      Quiz('Vòng while (n > 0) tách chữ số chạy bao nhiêu lần với n = 0?', ['0', '1', '10', 'Vô hạn'], 0, 'Vì vậy bài đếm chữ số phải xử lý riêng số 0.'),
      Quiz('BCNN nên tính thế nào để ít tràn số?', ['a * b / g', 'a / g * b', '(a + b) / g', 'a * (b % g)'], 1, 'a chia hết cho g nên chia trước vẫn đúng và số trung gian nhỏ hơn.'),
    ], ['Chữ số', 'Số học', 'Ước số']),
  Lesson('L03', 'Số nguyên tố và phân tích thừa số',
    'Nếu n là hợp số thì n có một ước không vượt quá √n. Do đó kiểm tra nguyên tố chỉ cần thử tới √n.\n\n'
    'Phân tích thừa số: với p từ 2, còn chia hết thì chia. Sau khi p² > n mà n > 1 thì phần còn lại là một thừa số nguyên tố.\n\n'
    'Khi có nhiều truy vấn tới 10^6–10^7, dùng sàng Eratosthenes: gạch các bội của mỗi số nguyên tố, bắt đầu từ p². Độ phức tạp O(N log log N).\n\n'
    'Số ước của n = p1^a1 · p2^a2… là (a1 + 1)(a2 + 1)…',
    'vector<bool> nt(N + 1, true);\nnt[0] = nt[1] = false;\nfor (long long i = 2; i * i <= N; i++)\n  if (nt[i])\n    for (long long j = i * i; j <= N; j += i) nt[j] = false;',
    [
      Quiz('Vì sao trong sàng, j bắt đầu từ i*i?', ['Để tiết kiệm bộ nhớ', 'Các bội nhỏ hơn đã bị số nguyên tố nhỏ hơn gạch', 'Vì i*i luôn nguyên tố', 'Để tránh chia cho 0'], 1, 'Bội k·i với k < i có thừa số nguyên tố nhỏ hơn i nên đã được gạch.'),
      Quiz('Phân tích 84 ra thừa số nguyên tố?', ['2·42', '2²·3·7', '2·3·14', '4·21'], 1, '84 = 4 · 21 = 2² · 3 · 7.'),
      Quiz('Số 2³·5² có bao nhiêu ước?', ['5', '6', '12', '8'], 2, '(3 + 1)(2 + 1) = 12.'),
      Quiz('10^5 truy vấn kiểm tra nguyên tố, mỗi số ≤ 10^6. Nên làm gì?', ['Chia thử từng số tới n', 'Sàng một lần rồi tra bảng', 'Dùng đệ quy', 'Sắp xếp trước'], 1, 'Sàng một lần O(N log log N), mỗi truy vấn O(1).'),
      Quiz('Số 1 là…', ['Nguyên tố', 'Hợp số', 'Không phải cả hai', 'Tùy quy ước đề'], 2, 'Đây là trường hợp biên hay bị quên.'),
    ], ['Số nguyên tố', 'Sàng nguyên tố', 'Ước số']),
  Lesson('L04', 'Vét cạn có kiểm soát',
    'Vét cạn là thử mọi khả năng. Nó đúng một cách hiển nhiên nên là điểm xuất phát tốt, và là công cụ để kiểm tra lời giải nhanh hơn.\n\n'
    'Ba cách giảm khối lượng:\n1. Bớt biến: nếu a + b + c = n thì chỉ duyệt a, b.\n2. Giới hạn miền: ước chỉ cần tới √n; chiều dài chỉ cần tới giá trị lớn nhất.\n3. Cắt sớm: dừng khi không thể tốt hơn đáp án hiện có.\n\n'
    'Với tối đa 20 phần tử, dùng số nhị phân để duyệt mọi tập con.',
    'for (int mask = 0; mask < (1 << n); mask++) {\n  int tong = 0;\n  for (int i = 0; i < n; i++)\n    if (mask >> i & 1) tong += a[i];\n  if (tong == S) dem++;\n}',
    [
      Quiz('Tìm x, y, z ≥ 0 với x + y + z = 1000. Cách duyệt hợp lý?', ['3 vòng lặp', '2 vòng lặp rồi suy ra z', '1 vòng lặp', 'Đệ quy 1000 tầng'], 1, 'z = 1000 − x − y, chỉ cần kiểm tra z ≥ 0.'),
      Quiz('Số tập con của 20 phần tử?', ['400', 'Khoảng 10^4', 'Khoảng 10^6', 'Khoảng 10^9'], 2, '2^20 = 1 048 576.'),
      Quiz('Lợi ích lớn nhất của việc viết thêm bản vét cạn?', ['Nộp cho nhanh', 'So kết quả với bản tối ưu trên dữ liệu nhỏ', 'Tốn ít bộ nhớ', 'Không cần đọc đề'], 1, 'Đối chiếu trên dữ liệu ngẫu nhiên nhỏ giúp tìm lỗi rất nhanh.'),
      Quiz('mask >> i & 1 cho biết điều gì?', ['Phần tử i có được chọn', 'Tổng của tập', 'Số phần tử', 'mask có chẵn'], 0, 'Bit thứ i của mask bằng 1 nghĩa là chọn phần tử i.'),
      Quiz('Duyệt hai cạnh hình chữ nhật có diện tích n, nên duyệt cạnh nhỏ tới đâu?', ['n', 'n/2', '√n', 'log n'], 2, 'Cạnh nhỏ không thể vượt √n.'),
    ], ['Vét cạn', 'Mô phỏng']),
  Lesson('L05', 'Xâu ký tự',
    'string trong C++ đánh chỉ số từ 0. s.size() trả về kiểu không dấu, nên s.size() − 1 với xâu rỗng là một số khổng lồ.\n\n'
    'cin >> s dừng ở dấu cách. Muốn đọc cả dòng dùng getline; nếu trước đó có cin >> n thì phải bỏ ký tự xuống dòng còn sót bằng cin.ignore().\n\n'
    'Đổi chữ số ký tự sang số: c − \'0\'. Đếm chữ cái bằng mảng 26 phần tử với chỉ số c − \'a\'.\n\n'
    's += c là O(1) trung bình; còn s = s + c tạo bản sao nên O(n) mỗi lần.',
    'int dem[26] = {};\nfor (char c : s) dem[c - \'a\']++;\n\nbool doiXung(const string& s) {\n  int i = 0, j = (int)s.size() - 1;\n  while (i < j) if (s[i++] != s[j--]) return false;\n  return true;\n}',
    [
      Quiz('Sau cin >> n, gọi getline(cin, s) thường nhận được gì?', ['Dòng tiếp theo', 'Xâu rỗng', 'Lỗi biên dịch', 'Số n'], 1, 'Ký tự xuống dòng sau n vẫn còn trong bộ đệm.'),
      Quiz('Vòng for (int i = 0; i < s.size() − 1; i++) nguy hiểm khi nào?', ['s dài', 's rỗng', 's có dấu cách', 's viết hoa'], 1, 'size() không dấu: 0 − 1 thành số rất lớn.'),
      Quiz('Ký tự \'7\' đổi thành số 7 bằng?', ['(int)\'7\'', '\'7\' − \'0\'', '\'7\' + 0', 'int("7")'], 1, '(int)\'7\' là mã ASCII 55.'),
      Quiz('Kiểm tra xâu dài n có đối xứng tốn?', ['O(1)', 'O(log n)', 'O(n)', 'O(n²)'], 2, 'So từng cặp hai đầu, khoảng n/2 phép so sánh.'),
      Quiz('Ghép 10^5 ký tự, cách nào chậm?', ['s += c', 's.push_back(c)', 's = s + c', 'reserve rồi push_back'], 2, 's = s + c sao chép toàn bộ xâu mỗi lần nên tổng O(n²).'),
    ], ['Xâu']),
  Lesson('L06', 'Mảng và kỹ thuật duyệt một lượt',
    'Rất nhiều bài mảng chỉ cần duyệt một lần và nhớ vài thông tin về phần đã đi qua: lớn nhất, nhỏ nhất, tổng, vị trí gần nhất, độ dài đoạn hiện tại.\n\n'
    'Hãy phát biểu rõ: "Sau khi xử lý i phần tử, biến X đang giữ …". Câu này gọi là bất biến, nó giúp bạn khởi tạo và cập nhật đúng.\n\n'
    'Lỗi thường gặp: khởi tạo max = 0 khi mảng toàn số âm; quên cập nhật đáp án sau vòng lặp cho đoạn cuối; truy cập a[i + 1] khi i là phần tử cuối.',
    'int best = 1, len = 1;            // đoạn tăng liên tiếp dài nhất\nfor (int i = 1; i < n; i++) {\n  len = (a[i] > a[i - 1]) ? len + 1 : 1;\n  best = max(best, len);\n}',
    [
      Quiz('Tìm max của mảng có thể toàn số âm, khởi tạo thế nào?', ['max = 0', 'max = a[0]', 'max = −1', 'max = n'], 1, 'Bắt đầu bằng một phần tử thật của mảng.'),
      Quiz('Muốn đếm phần tử lớn hơn mọi phần tử bên phải, nên duyệt?', ['Trái sang phải', 'Phải sang trái, giữ max', 'Hai vòng lặp', 'Sắp xếp trước'], 1, 'Đi từ phải, max hiện tại chính là max của phần bên phải.'),
      Quiz('Trong mã mẫu, len = 1 khi a[i] ≤ a[i−1] nghĩa là?', ['Đoạn cũ kéo dài', 'Bắt đầu đoạn mới tại i', 'Bỏ qua i', 'Mảng đã hết'], 1, 'Phần tử i tự nó là một đoạn dài 1.'),
      Quiz('Bất biến dùng để làm gì?', ['Tăng tốc', 'Kiểm tra logic khởi tạo và cập nhật', 'Giảm bộ nhớ', 'Thay cho test'], 1, 'Nếu bất biến đúng trước và sau mỗi bước thì kết quả cuối đúng.'),
      Quiz('Chỉ số hợp lệ của vector có n phần tử?', ['1..n', '0..n', '0..n−1', '1..n−1'], 2, 'Truy cập a[n] là lỗi không xác định.'),
    ], ['Mảng', 'Duyệt mảng', 'Quan sát']),
  Lesson('L07', 'Sắp xếp và ứng dụng',
    'sort trong C++ chạy O(n log n). Sau khi sắp xếp, các giá trị bằng nhau nằm cạnh nhau, các giá trị gần nhau nằm gần nhau: rất nhiều bài trở nên đơn giản.\n\n'
    'Hàm so sánh phải là "nhỏ hơn hẳn": trả về false khi hai phần tử bằng nhau. Dùng <= có thể làm chương trình chạy sai hoặc dừng đột ngột.\n\n'
    'Khi giá trị nhỏ (≤ 10^6), đếm phân phối cho O(n + giá trị lớn nhất).\n\n'
    'Bất đẳng thức hoán vị: tổng a[i]·b[i] nhỏ nhất khi một dãy tăng, một dãy giảm.',
    'sort(v.begin(), v.end(), [](const auto& x, const auto& y) {\n  if (x.diem != y.diem) return x.diem > y.diem; // điểm giảm\n  return x.ten < y.ten;                         // tên tăng\n});',
    [
      Quiz('Hàm so sánh nào SAI?', ['a < b', 'a > b', 'a <= b', 'a.x < b.x'], 2, 'Phải trả về false khi hai phần tử bằng nhau.'),
      Quiz('Sắp xếp 10^6 số trong khoảng 0..100, nhanh nhất?', ['sort', 'Đếm phân phối', 'Nổi bọt', 'Chèn'], 1, 'Chỉ cần mảng đếm 101 ô.'),
      Quiz('Tìm hai phần tử có hiệu nhỏ nhất?', ['So mọi cặp', 'Sắp xếp rồi so các cặp kề nhau', 'Lấy hai số nhỏ nhất', 'Lấy max − min'], 1, 'Sau khi sắp xếp, hiệu nhỏ nhất nằm ở hai phần tử kề nhau.'),
      Quiz('Min của tổng a[i]·b[i] khi được hoán vị b?', ['Cùng tăng', 'a tăng, b giảm', 'Giữ nguyên', 'Cùng giảm'], 1, 'Ghép số lớn với số nhỏ.'),
      Quiz('Phần tử nhỏ thứ k sau khi sort tăng (đánh số từ 0)?', ['v[k]', 'v[k−1]', 'v[n−k]', 'v[k+1]'], 1, 'Nhỏ thứ nhất là v[0].'),
    ], ['Sắp xếp', 'Đếm phân phối', 'Đếm']),
  Lesson('L08', 'Tổng tiền tố',
    'Đặt S[0] = 0, S[i] = a[1] + … + a[i]. Tổng đoạn [l, r] là S[r] − S[l − 1]. Chuẩn bị O(n), mỗi truy vấn O(1).\n\n'
    'Đếm số đoạn có tính chất "tổng bằng K": đoạn (l, r] thỏa khi S[r] − S[l] = K. Duyệt r, đếm xem trước đó có bao nhiêu S[l] = S[r] − K.\n\n'
    'Cùng ý tưởng: tổng chẵn (hai tiền tố cùng tính chẵn lẻ), số a bằng số b (đổi thành +1/−1 rồi đếm tổng 0).\n\n'
    'Nhớ tính cả tiền tố rỗng S[0], và dùng long long.',
    'map<long long, long long> dem;\ndem[0] = 1;                 // tiền tố rỗng\nlong long s = 0, kq = 0;\nfor (int x : a) {\n  s += x;\n  kq += dem.count(s - K) ? dem[s - K] : 0;\n  dem[s]++;\n}',
    [
      Quiz('Tổng đoạn [3, 7] bằng?', ['S[7] − S[3]', 'S[7] − S[2]', 'S[8] − S[3]', 'S[7] + S[3]'], 1, 'Phải trừ phần tới l − 1 = 2.'),
      Quiz('Quên dem[0] = 1 sẽ mất những đoạn nào?', ['Đoạn bắt đầu từ phần tử đầu', 'Đoạn dài 1', 'Đoạn cuối', 'Không mất'], 0, 'Các đoạn đó ghép với tiền tố rỗng.'),
      Quiz('10^5 truy vấn tổng trên 10^5 phần tử, cộng trực tiếp tốn tối đa?', ['10^5', '10^7', '10^10', '10^6'], 2, 'Mỗi truy vấn có thể dài 10^5.'),
      Quiz('Đếm đoạn có tổng chẵn: hai tiền tố phải?', ['Khác tính chẵn lẻ', 'Cùng tính chẵn lẻ', 'Đều bằng 0', 'Đều dương'], 1, 'Hiệu của hai số cùng tính chẵn lẻ là số chẵn.'),
      Quiz('Có 5 tiền tố cùng giá trị (kể cả S[0]). Tạo ra bao nhiêu đoạn tổng 0?', ['5', '10', '4', '25'], 1, 'Số cặp C(5, 2) = 10.'),
    ], ['Tổng tiền tố', 'Cửa sổ trượt']),
  Lesson('L09', 'Hai con trỏ và cửa sổ trượt',
    'Khi một biên tiến mà biên kia không bao giờ phải lùi, ta dùng hai con trỏ và mỗi con trỏ đi nhiều nhất n bước: tổng O(n).\n\n'
    'Dạng 1 – hai đầu tiến vào nhau: tìm cặp có tổng bằng X trên dãy đã sắp xếp. Tổng nhỏ quá thì tăng trái, lớn quá thì giảm phải.\n\n'
    'Dạng 2 – cửa sổ: mở rộng phải, khi vi phạm điều kiện thì thu trái.\n\n'
    'Dạng 3 – trộn hai dãy đã sắp xếp.\n\nCửa sổ cho "tổng ≤ K" chỉ đúng khi mọi phần tử không âm.',
    'int i = 0, j = n - 1;          // a đã sắp xếp tăng\nwhile (i < j) {\n  long long t = 1LL * a[i] + a[j];\n  if (t == X) { /* tìm thấy */ break; }\n  if (t < X) i++; else j--;\n}',
    [
      Quiz('Vì sao vòng lặp hai con trỏ là O(n) dù có while lồng trong for?', ['Vì n nhỏ', 'Mỗi con trỏ chỉ tiến, tổng số bước ≤ 2n', 'Vì có break', 'Vì dùng long long'], 1, 'Đây là cách tính chi phí khấu hao.'),
      Quiz('a[i] + a[j] < X trên dãy tăng, cần?', ['j--', 'i++', 'Cả hai', 'Dừng'], 1, 'Muốn tổng lớn hơn thì tăng phần tử nhỏ.'),
      Quiz('Cửa sổ "tổng ≤ K" sai khi mảng có?', ['Số 0', 'Số âm', 'Số lớn', 'Số trùng'], 1, 'Có số âm thì thu cửa sổ có thể làm tổng tăng.'),
      Quiz('Điều kiện để dạng hai đầu tiến vào nhau đúng?', ['n chẵn', 'Dãy đã sắp xếp', 'Không trùng', 'Toàn dương'], 1, 'Nhờ thứ tự mới biết nên dịch con trỏ nào.'),
      Quiz('Trộn hai dãy đã sắp dài n và m tốn?', ['O(n·m)', 'O(n + m)', 'O(log n)', 'O(n²)'], 1, 'Mỗi bước lấy ra một phần tử.'),
    ], ['Hai con trỏ', 'Cửa sổ trượt']),
  Lesson('L10', 'Tham lam',
    'Tham lam chọn phương án tốt nhất trước mắt và không quay lại. Nó nhanh nhưng chỉ đúng khi chứng minh được.\n\n'
    'Cách chứng minh thường dùng – đổi chỗ: giả sử có lời giải tối ưu khác, ta đổi một lựa chọn của nó thành lựa chọn tham lam mà kết quả không tệ hơn.\n\n'
    'Trước khi tin một ý tham lam, hãy thử tìm phản ví dụ nhỏ. Ví dụ đổi tiền với mệnh giá 1, 3, 4: trả 6 thì tham lam cho 4+1+1 (3 tờ), trong khi 3+3 chỉ 2 tờ.\n\n'
    'Hầu hết bài tham lam bắt đầu bằng sắp xếp theo một tiêu chí đúng.',
    '// Chọn được nhiều công việc không chồng nhau nhất:\nsort(v.begin(), v.end(), [](auto& x, auto& y) { return x.end < y.end; });\nint cuoi = -1, dem = 0;\nfor (auto& c : v)\n  if (c.begin >= cuoi) { dem++; cuoi = c.end; }',
    [
      Quiz('Xếp nhiều cuộc họp nhất vào một phòng, sắp theo?', ['Giờ bắt đầu', 'Giờ kết thúc', 'Độ dài', 'Tên'], 1, 'Kết thúc sớm nhất để lại nhiều thời gian nhất.'),
      Quiz('Mệnh giá 1, 3, 4, trả 6. Số tờ ít nhất?', ['1', '2', '3', '4'], 1, '3 + 3; tham lam chọn 4 trước sẽ cho 3 tờ.'),
      Quiz('Cách nhanh nhất để bác bỏ một ý tham lam?', ['Chứng minh', 'Tìm phản ví dụ nhỏ', 'Đo thời gian', 'Đổi kiểu dữ liệu'], 1, 'Chỉ cần một phản ví dụ.'),
      Quiz('Số nhỏ nhất có tổng chữ số 20 và 3 chữ số?', ['299', '399', '992', '389'], 0, 'Đi từ trái, đặt chữ số nhỏ nhất mà phần sau vẫn đủ chỗ.'),
      Quiz('Lập luận "đổi chỗ" dùng để?', ['Tăng tốc sort', 'Chứng minh lựa chọn tham lam không tệ hơn tối ưu', 'Hoán đổi biến', 'Giảm bộ nhớ'], 1, 'Biến dần lời giải tối ưu thành lời giải tham lam.'),
    ], ['Tham lam']),
  Lesson('L11', 'Tìm kiếm nhị phân',
    'Nếu điều kiện P(x) có dạng sai, sai, …, đúng, đúng thì tìm được ranh giới sau O(log n) bước.\n\n'
    'Trên mảng đã sắp xếp: lower_bound trả về vị trí đầu tiên ≥ x, upper_bound là đầu tiên > x. Số phần tử bằng x là hiệu của hai vị trí.\n\n'
    'Tìm nhị phân theo đáp án: thay vì tính trực tiếp giá trị nhỏ nhất, hãy hỏi "với giá trị x có làm được không?" rồi thu hẹp.\n\n'
    'Để không lặp vô hạn: giữ lo luôn sai, hi luôn đúng, dừng khi hi − lo = 1. Tính giữa bằng lo + (hi − lo) / 2 để tránh tràn.',
    'long long lo = 0, hi = 1e18;     // P(lo) sai, P(hi) đúng\nwhile (hi - lo > 1) {\n  long long mid = lo + (hi - lo) / 2;\n  if (P(mid)) hi = mid; else lo = mid;\n}\n// hi là giá trị nhỏ nhất thỏa P',
    [
      Quiz('Tìm nhị phân cần điều kiện gì?', ['Dãy có số nguyên', 'P(x) đơn điệu', 'n là lũy thừa của 2', 'Không trùng'], 1, 'Chỉ đổi từ sai sang đúng một lần.'),
      Quiz('Miền 10^18 giá trị cần khoảng bao nhiêu bước?', ['18', '60', '1000', '10^9'], 1, 'log2(10^18) ≈ 60.'),
      Quiz('Đếm số phần tử bằng x trong mảng đã sort?', ['upper_bound − lower_bound', 'lower_bound', 'n − lower_bound', 'upper_bound'], 0, 'Đoạn [lower, upper) chứa đúng các phần tử bằng x.'),
      Quiz('Vì sao viết lo + (hi − lo) / 2?', ['Nhanh hơn', 'Tránh lo + hi bị tràn', 'Làm tròn lên', 'Bắt buộc cú pháp'], 1, 'lo + hi có thể vượt giới hạn kiểu.'),
      Quiz('Trong mẫu trên, sau vòng lặp đáp án nhỏ nhất thỏa P là?', ['lo', 'hi', 'mid', 'lo + hi'], 1, 'hi luôn giữ giá trị thỏa P.'),
    ], ['Toán cơ bản', 'Tham lam']),
  Lesson('L12', 'Cấu trúc dữ liệu có sẵn',
    '• vector: mảng co giãn, truy cập O(1).\n• set / map: cây cân bằng, thêm/xóa/tìm O(log n), duyệt theo thứ tự tăng.\n• unordered_map: trung bình O(1), không có thứ tự.\n• queue: vào trước ra trước. stack: vào sau ra trước.\n• priority_queue: lấy phần tử lớn nhất O(log n).\n• deque: thêm/xóa hai đầu O(1).\n\n'
    'Lưu ý: m[k] trên map sẽ TẠO khóa k nếu chưa có. Chỉ muốn kiểm tra thì dùng count hoặc find.\n\n'
    'Danh sách liên kết bằng hai mảng L[], R[] rất tiện khi phải chuyển phần tử liên tục.',
    'map<int, int> dem;\nfor (int x : a) dem[x]++;\nfor (auto [gt, sl] : dem) cout << gt << ":" << sl << "\\n";\n\npriority_queue<int, vector<int>, greater<int>> nhoNhat;',
    [
      Quiz('Đếm giá trị khác nhau và in theo thứ tự tăng, dùng?', ['queue', 'map', 'stack', 'unordered_map'], 1, 'map giữ khóa theo thứ tự tăng.'),
      Quiz('if (m[k] == 0) có tác dụng phụ gì?', ['Xóa k', 'Tạo khóa k nếu chưa có', 'Không có', 'Sắp xếp lại'], 1, 'Dùng m.count(k) để chỉ kiểm tra.'),
      Quiz('Kiểm tra dãy ngoặc đúng dùng?', ['queue', 'stack', 'set', 'deque'], 1, 'Ngoặc mở sau cùng phải đóng trước.'),
      Quiz('Liên tục lấy phần tử lớn nhất rồi thêm phần tử mới?', ['vector + sort mỗi lần', 'priority_queue', 'stack', 'queue'], 1, 'Mỗi thao tác O(log n).'),
      Quiz('Chuyển một người trong hàng 10^5 người, 10^5 lần?', ['vector erase/insert', 'Danh sách liên kết', 'Sắp xếp lại', 'Xâu ký tự'], 1, 'Nối lại vài liên kết là O(1); erase trên vector là O(n).'),
    ], ['Hàng đợi', 'Danh sách liên kết', 'Tập hợp', 'Đếm phân phối']),
  Lesson('L13', 'Quy hoạch động và chiến thuật phòng thi',
    'Quy hoạch động (QHĐ) dùng khi bài toán lớn ghép được từ các bài con lặp lại. Bốn bước: (1) định nghĩa dp[i] bằng lời, (2) công thức chuyển, (3) giá trị cơ sở, (4) thứ tự tính.\n\n'
    'Ví dụ leo cầu thang 1 hoặc 2 bậc: dp[i] = dp[i−1] + dp[i−2].\n\n'
    'Chiến thuật phòng thi:\n1. Đọc hết đề, ghi giới hạn và đoán độ phức tạp.\n2. Làm bài chắc điểm trước; bài khó viết bản vét cạn lấy điểm phần.\n3. Trước khi nộp: thử ví dụ, n = 1, giá trị lớn nhất, tất cả bằng nhau.\n4. Dành 10 phút cuối kiểm tra tên tệp, kiểu dữ liệu, mảng đủ lớn.',
    'vector<long long> dp(n + 1);\ndp[0] = 1;\nfor (int i = 1; i <= n; i++) {\n  dp[i] = dp[i - 1];\n  if (i >= 2) dp[i] += dp[i - 2];\n}',
    [
      Quiz('Bước đầu tiên khi làm QHĐ?', ['Viết vòng lặp', 'Định nghĩa dp[i] nghĩa là gì', 'Khai báo mảng lớn', 'Tối ưu bộ nhớ'], 1, 'Định nghĩa rõ thì công thức mới đúng.'),
      Quiz('Số cách leo 5 bậc, mỗi lần 1 hoặc 2 bậc?', ['5', '8', '13', '10'], 1, 'dp: 1, 1, 2, 3, 5, 8.'),
      Quiz('Không nghĩ ra lời giải tối ưu, nên?', ['Bỏ trống', 'Viết vét cạn đúng cho dữ liệu nhỏ', 'Đoán công thức', 'In số ngẫu nhiên'], 1, 'Nhiều bài có điểm phần cho dữ liệu nhỏ.'),
      Quiz('Bộ thử nào hay lộ lỗi nhất?', ['Chỉ ví dụ trong đề', 'n = 1, giá trị lớn nhất, tất cả bằng nhau', 'Số ngẫu nhiên vừa', 'Không cần thử'], 1, 'Các trường hợp biên.'),
      Quiz('QHĐ khác chia để trị ở chỗ?', ['Bài con lặp lại được lưu lại', 'Không dùng mảng', 'Luôn nhanh hơn', 'Không cần cơ sở'], 0, 'Lưu kết quả bài con để không tính lại.'),
    ], ['Tham lam', 'Vòng lặp']),
];
