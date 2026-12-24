#pragma once
// Phát hiện có khuôn mặt hay không bằng API sẵn có của Windows. Hình chỉ nằm trong bộ nhớ.
// Gọi lại từ luồng nền: state 1 = thấy mặt, 0 = không thấy, -1 = lỗi (kèm lời giải thích UTF-8).
using FaceCallback = void (*)(int state, int percent, const char* error);
void CameraFaceStart(FaceCallback cb);
void CameraFaceStop();
