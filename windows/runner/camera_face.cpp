#include "camera_face.h"

#include <windows.h>

#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Capture.Frames.h>
#include <winrt/Windows.Media.Capture.h>
#include <winrt/Windows.Media.FaceAnalysis.h>
#include <winrt/Windows.Media.MediaProperties.h>

#include <atomic>
#include <condition_variable>
#include <mutex>
#include <string>
#include <thread>

using namespace winrt;
using namespace winrt::Windows::Graphics::Imaging;
using namespace winrt::Windows::Media::Capture;
using namespace winrt::Windows::Media::Capture::Frames;
using namespace winrt::Windows::Media::FaceAnalysis;

namespace {
std::thread worker;
std::mutex mu;
std::condition_variable cv;
bool stopping = false;

bool WaitStop(int ms) {
  std::unique_lock<std::mutex> l(mu);
  return cv.wait_for(l, std::chrono::milliseconds(ms), [] { return stopping; });
}

void Loop(FaceCallback cb) {
  try {
    init_apartment(apartment_type::multi_threaded);
    if (!FaceDetector::IsSupported()) {
      cb(-1, 0, "Windows trên máy này không có bộ phát hiện khuôn mặt.");
      return;
    }
    MediaCapture cap;
    MediaCaptureInitializationSettings st;
    st.StreamingCaptureMode(StreamingCaptureMode::Video);
    st.MemoryPreference(MediaCaptureMemoryPreference::Cpu);
    cap.InitializeAsync(st).get();
    MediaFrameSource src{nullptr};
    for (auto const& kv : cap.FrameSources())
      if (kv.Value().Info().SourceKind() == MediaFrameSourceKind::Color) { src = kv.Value(); break; }
    if (!src) {
      cb(-1, 0, "Không tìm thấy camera màu.");
      return;
    }
    auto reader = cap.CreateFrameReaderAsync(src, Windows::Media::MediaProperties::MediaEncodingSubtypes::Nv12()).get();
    if (reader.StartAsync().get() != MediaFrameReaderStartStatus::Success) {
      cb(-1, 0, "Camera đang được ứng dụng khác dùng.");
      return;
    }
    auto det = FaceDetector::CreateAsync().get();
    unsigned hist = 0;
    int empty = 0;
    while (!WaitStop(1000)) {
      auto f = reader.TryAcquireLatestFrame();
      auto v = f ? f.VideoMediaFrame() : nullptr;
      auto bmp = v ? v.SoftwareBitmap() : nullptr;
      if (!bmp) {
        if (++empty == 10) cb(-1, 0, "Camera không gửi hình.");
        if (empty >= 10) break;
        continue;
      }
      empty = 0;
      auto gray = SoftwareBitmap::ConvertTo(bmp, BitmapPixelFormat::Gray8, BitmapAlphaMode::Ignore);
      bool seen = det.DetectFacesAsync(gray).get().Size() > 0;
      hist = ((hist << 1) | (seen ? 1u : 0u)) & 31u;
      int n = 0;
      for (unsigned x = hist; x; x >>= 1) n += x & 1;
      // Độ tin cậy = tỉ lệ khung hình có mặt trong 5 giây gần nhất.
      cb(n > 0 ? 1 : 0, n * 20, nullptr);
    }
    reader.StopAsync().get();
    cap.Close();
  } catch (hresult_error const& e) {
    std::string m = e.code() == HRESULT_FROM_WIN32(ERROR_ACCESS_DENIED)
                        ? "Windows đang chặn camera (Cài đặt Windows → Quyền riêng tư → Camera)."
                        : "Không mở được camera: " + to_string(e.message());
    cb(-1, 0, m.c_str());
  } catch (...) {
    cb(-1, 0, "Không mở được camera.");
  }
}
}  // namespace

void CameraFaceStart(FaceCallback cb) {
  CameraFaceStop();
  stopping = false;
  worker = std::thread(Loop, cb);
}

void CameraFaceStop() {
  {
    std::lock_guard<std::mutex> l(mu);
    stopping = true;
  }
  cv.notify_all();
  if (worker.joinable()) worker.join();
}
