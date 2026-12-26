# Học Tập 13 Ngày

Ứng dụng cá nhân cho Android và Windows: lịch 13 ngày, 200 bài C++, 13 bài thuật toán kèm quiz, guitar 15 phút mỗi ngày và khóa ứng dụng gây xao nhãng khi trễ hạn. Dữ liệu nằm trên máy; không có máy chủ, không cần tài khoản hay API key.

## Cài đặt

Tải ở tab **Actions** của kho này → lần chạy `build` mới nhất có dấu xanh → mục *Artifacts*.

| Tệp | Dùng cho |
|---|---|
| `HocTap13Ngay-caidat-windows` | Bộ cài `HocTap13Ngay-CaiDat.exe` (Windows 10/11 64-bit, không cần quyền quản trị) |
| `HocTap13Ngay-windows` | Bản giải nén chạy `hoctap13.exe` |
| `HocTap13Ngay-android` | `app-release.apk` (Android 8 trở lên) |

1. **Windows**: chạy bộ cài. Tệp chưa có chữ ký số nên SmartScreen có thể cảnh báo: *Thông tin thêm → Vẫn chạy*.
2. **Trình biên dịch C++**, một lần, trong PowerShell rồi mở lại ứng dụng:
   ```
   winget install -e --id BrechtSanders.WinLibs.POSIX.UCRT
   ```
   Có sẵn Code::Blocks/Dev-C++ thì chọn thẳng `g++.exe` trong *Cài đặt → Trình biên dịch C++*. Bấm **Chạy thử** để kiểm tra.
3. **Android**: chép APK sang máy, mở và cho phép cài từ nguồn này.
4. **Gói đề**: trên từng máy, *Cài đặt → Gói đề từ sách* → chọn `GoiDe_200bai.zip`. Gói được giao riêng vì kho này công khai còn nội dung sách thì không phải của kho.
5. **Ghép nối**: chỉ cần thiết lập lịch ở **một** máy. Ở máy còn lại bấm *Ghép nối và lấy lịch* ngay màn hình đầu. Nếu cả hai máy đã có lịch, điện thoại sẽ hỏi giữ lịch nào. Hai máy phải cùng phiên bản. Máy tính *Cài đặt → Ghép nối → Tạo mã*; nhập mã trên điện thoại. Hai máy cùng mạng Wi-Fi. Windows hỏi tường lửa thì chọn mạng **Riêng tư**. Nếu không tự tìm thấy nhau, nhập địa chỉ IP hiện trên máy tính.
6. **Chấm bài từ điện thoại**: bật *Chấm bài giúp điện thoại đã ghép nối* trên máy tính. Lần đầu gửi, điện thoại hỏi đồng ý.
7. **Khóa ứng dụng**: *Cài đặt → Khóa ứng dụng khi trễ hạn* trên từng máy: cấp quyền, chọn ứng dụng, bật công tắc.

### Quyền trên Android

| Quyền | Để làm gì | Bắt buộc để khóa |
|---|---|---|
| Xem ứng dụng đang mở | biết khi bạn mở ứng dụng đã chọn | có |
| Hiển thị trên ứng dụng khác | phủ màn hình nhắc | có |
| Thông báo | luôn hiện dịch vụ đang chạy | nên có |
| Trạng thái cuộc gọi | tạm mở khóa khi có cuộc gọi đến; không đọc số | có |
| Đọc thông báo | nhận biết cuộc gọi đến của Zalo, Messenger; chỉ xem *loại* thông báo | không |
| Micro, Camera | guitar, nhắc tập trung | không |

Android 13 trở lên có thể chặn hai quyền đầu với APK cài ngoài: vào *Thông tin ứng dụng → ⋮ → Cho phép chế độ cài đặt bị hạn chế*.

## Kiến trúc

```
lib/core   lịch, kho bài, chấm bài, đồng bộ, tính khóa, nhận hợp âm (Dart thuần, có kiểm thử)
lib/ui     giao diện tiếng Việt
android/   FocusService (canh giờ, phủ màn hình), Calls (cuộc gọi), FaceCamera
windows/   sandbox/ (cpp_sandbox.exe), runner/native_bridge (thu nhỏ ứng dụng), camera_face
tools/bank sinh và đối chiếu bộ ca kiểm thử (Python, chỉ dùng khi phát triển)
tools/camera thu_camera.py: chạy thử nhận diện mặt và nhắc nhở bằng webcam, không cần cài app
```

- **Lịch**: tránh lớp học thêm (cộng thời gian đệm), giờ bận và giờ ngủ; chia đều độ khó, chèn nghỉ. Trễ thì chỉ *đề xuất*, bạn bấm xác nhận lịch mới đổi. Việc không xếp được sẽ liệt kê, không nhồi.
- **Đồng bộ**: máy tính mở cổng TCP 47813 (UDP 47814 để tự tìm). Mã ghép nối 100 bit → PBKDF2/HKDF → AES-256-GCM. Bản ghi mới hơn thắng.
- **Khóa**: không gửi "lệnh khóa". Hai máy cùng tính từ một lịch đã đồng bộ nên vẫn khóa và mở khớp nhau khi mất mạng; tự mở khi xong việc, tới giờ ngủ hoặc hết số giờ tối đa.

### Dữ liệu rời khỏi thiết bị

Chỉ sang máy còn lại đã ghép nối, qua mạng nội bộ: lịch, tiến độ, kết quả quiz/guitar, chỉnh sửa đề, danh sách ứng dụng khóa, trạng thái "có cuộc gọi". Mã C++ chỉ gửi khi bạn bấm chấm trên điện thoại (đã đồng ý) hoặc bật đồng bộ mã nguồn. Hình của phần nhắc tập trung và âm thanh micro không bao giờ được lưu hay gửi; video bạn tự quay chỉ nằm trên máy đó.

## Giới hạn cần biết

- **Android không tự chấm C++**: hệ điều hành không cho ứng dụng thường biên dịch và cách ly mã lạ một cách an toàn. Điện thoại gửi mã sang máy tính của bạn; không có máy tính thì trạng thái là *chưa chấm được*, không phải đúng.
- **Windows**: chương trình chạy trong AppContainer + Job Object (không mạng, không đọc tệp cá nhân, không ghi, không tạo tiến trình con). Không dựng được môi trường này thì ứng dụng từ chối chạy. Bước *biên dịch* thì chạy g++ ngoài AppContainer, chỉ giới hạn thời gian/bộ nhớ.
- **"Mã chạy đúng"** nghĩa là qua bộ ca của ứng dụng (ví dụ trong sách và ca tự sinh từ lời giải tham khảo), không phải bộ test gốc của tác giả.
- **Khóa trên Android** là màn hình phủ, không phải khóa cấp hệ thống. Bạn vẫn gỡ quyền hoặc tắt dịch vụ được. Một số hãng (Xiaomi, Oppo, Vivo…) tắt ứng dụng nền: cho phép tự khởi chạy và bỏ tối ưu pin.
- **Khóa trên Windows** là thu nhỏ cửa sổ, chỉ có tác dụng khi ứng dụng này đang mở. Chương trình chạy bằng quyền quản trị không thu nhỏ được; ứng dụng sẽ báo *KHÔNG khóa được*.
- **Cuộc gọi trên Windows**: không có API chung để biết cuộc gọi đến của Zalo, Teams… Máy tính chỉ tạm mở theo cuộc gọi trên điện thoại đã ghép nối và đang kết nối. Ứng dụng đang dùng micro thì không bị thu nhỏ.
- **Mất mạng giữa cuộc gọi**: máy còn lại giữ trạng thái tạm mở tối đa 10 phút.
- **Guitar**: nhận hợp âm trưởng, thứ và 7 bằng phổ âm; kết quả là ước lượng, sửa tay được.
- **Nhắc khi đang chơi**: trong giờ C++/giải thuật, mở ứng dụng đã chọn (cùng danh sách với phần khóa) quá 1 phút thì nhắc một lần. Chỉ xét ở máy đang mở, không đồng bộ. Mở trình duyệt để học hay để chơi thì ứng dụng không phân biệt được. Windows có thể giấu thông báo khi chơi game toàn màn hình.
- **Quay video học**: quay camera, màn hình, hoặc màn hình có ô camera ở góc; tốc độ x1, x10, x30, x100; chỉ khi bấm quay, không thu tiếng, chỉ lưu trên máy (Movies/HocTap13Ngay hoặc Video\HocTap13Ngay), không đồng bộ. Windows chỉ quay màn hình chính. Tắt máy đột ngột khi đang quay có thể hỏng video.
- **Camera**: chỉ biết có mặt người hướng về máy hay không, chỉ nhắc nhẹ. Khi đã bật, camera chỉ chạy trong giờ học C++/giải thuật; thao tác trong ứng dụng được tính là đang học; tạm nghỉ được 15 hoặc 30 phút; mỗi lần vắng chỉ nhắc một lần.

**Thoát an toàn**: nút *Thoát khẩn cấp* trong ứng dụng, hoặc giữ 5 giây trên màn hình khóa Android (dừng 60 phút ở cả hai máy nếu đang kết nối). Buộc dừng ứng dụng cũng gỡ khóa.

## Tự build

Cần Flutter 3.50.4.

```
flutter pub get
flutter test                        # kiểm thử lõi và giao diện
flutter build apk --release         # cần Android SDK, JDK 17+
flutter build windows --release     # cần Visual Studio (Desktop C++), chạy trên Windows
ISCC.exe tools\windows\installer.iss  # bộ cài, cần Inno Setup 6
```

Kiểm thử hộp cát trên Windows: đặt `CPP_SANDBOX` là đường dẫn `cpp_sandbox.exe` rồi `flutter test test/windows_sandbox_test.dart`.
Chụp hình giao diện: `SHOT=<thư mục> flutter test test/ui_test.dart`.

**Ký APK**: mặc định dùng khóa debug tạo mới ở mỗi lần build, nên cài đè bản sau có thể phải gỡ bản trước (mất dữ liệu trên điện thoại; hãy ghép nối hoặc chép bản sao lưu trước). Muốn dùng khóa riêng, thêm secrets của kho: `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`.

**Bộ ca kiểm thử**: `cd tools/bank && python3 gen.py` sinh lại; `python3 brute.py` đối chiếu với lời giải vét cạn độc lập.
