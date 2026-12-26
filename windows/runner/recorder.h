#pragma once
#include <cstdint>
#include <string>
#include <vector>

// Quay camera hoặc màn hình chính thành tệp MP4 trên máy này. Không có âm thanh, không gửi đi đâu.
struct RecordEvent {
  enum State { kError = -1, kPreview = 0, kStarted = 1, kDone = 2 } state;
  std::string text;  // kDone: đường dẫn tệp; kError: lời giải thích (UTF-8)
  std::string note;  // kDone: lý do tự dừng, nếu có
  int w = 0, h = 0;
  std::vector<uint8_t> rgba;  // kPreview: hình nhỏ để căn góc máy, chỉ ở trong bộ nhớ
};
// Gọi từ luồng nền; bên nhận giữ và xóa con trỏ.
using RecordCallback = void (*)(RecordEvent*);

enum class RecordMode { kCamera, kScreen, kBoth };  // kBoth: màn hình có ô camera ở góc
void RecordStart(RecordMode mode, int speed, const std::wstring& path, RecordCallback cb);
// wait = false: báo dừng rồi trả về ngay, kết quả tới bằng kDone.
void RecordStop(bool wait);
