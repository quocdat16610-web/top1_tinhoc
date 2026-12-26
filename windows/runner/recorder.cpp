#include "recorder.h"

#include <windows.h>

#include "pip.h"

#include <mfapi.h>
#include <mfidl.h>
#include <mfreadwrite.h>

#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Foundation.h>
#include <winrt/Windows.Graphics.Imaging.h>
#include <winrt/Windows.Media.Capture.Frames.h>
#include <winrt/Windows.Media.Capture.h>
#include <winrt/Windows.Media.MediaProperties.h>
#include <winrt/Windows.Storage.Streams.h>

#include <algorithm>
#include <chrono>
#include <condition_variable>
#include <memory>
#include <mutex>
#include <thread>

#pragma comment(lib, "mfplat.lib")
#pragma comment(lib, "mfreadwrite.lib")
#pragma comment(lib, "mfuuid.lib")
#pragma comment(lib, "gdi32.lib")
#pragma comment(lib, "user32.lib")

using namespace winrt;
using namespace winrt::Windows::Graphics::Imaging;
using namespace winrt::Windows::Media::Capture;
using namespace winrt::Windows::Media::Capture::Frames;
using Clock = std::chrono::steady_clock;

namespace {
std::thread worker;
std::mutex mu;
std::condition_variable cv;
bool stopping = false;

struct Failure {
  std::string why;
};

bool WaitUntil(Clock::time_point t) {
  std::unique_lock<std::mutex> l(mu);
  return cv.wait_until(l, t, [] { return stopping; });
}

// Nguồn hình: điền khung BGRA (dòng trên cùng trước). false = chưa có khung mới.
struct Source {
  int w = 0, h = 0;
  virtual ~Source() = default;
  virtual bool Grab(std::vector<uint8_t>& px) = 0;
  // Hình để xem trước góc máy, mặc định là chính khung vừa quay.
  virtual const std::vector<uint8_t>& View(const std::vector<uint8_t>& px, int& vw, int& vh) {
    vw = w;
    vh = h;
    return px;
  }
};

struct Screen : Source {
  int sw = 0, sh = 0, sx = 0, sy = 0;
  HDC dc = nullptr, mem = nullptr;
  HBITMAP bmp = nullptr;
  HGDIOBJ old = nullptr;
  void* bits = nullptr;
  Screen() {
    DEVMODEW m{};
    m.dmSize = sizeof m;
    if (!EnumDisplaySettingsW(nullptr, ENUM_CURRENT_SETTINGS, &m)) throw Failure{"Không đọc được kích thước màn hình."};
    sw = (int)m.dmPelsWidth;
    sh = (int)m.dmPelsHeight;
    double k = std::min(1.0, 1920.0 / std::max(sw, sh));
    w = (int)(sw * k) & ~1;
    h = (int)(sh * k) & ~1;
    dc = GetDC(nullptr);
    mem = CreateCompatibleDC(dc);
    BITMAPINFO bi{};
    bi.bmiHeader = {sizeof(BITMAPINFOHEADER), w, -h, 1, 32, BI_RGB};
    bmp = CreateDIBSection(mem, &bi, DIB_RGB_COLORS, &bits, nullptr, 0);
    if (!bmp) throw Failure{"Không đủ bộ nhớ để quay màn hình."};
    old = SelectObject(mem, bmp);
    SetStretchBltMode(mem, HALFTONE);
  }
  ~Screen() override {
    if (old) SelectObject(mem, old);
    if (bmp) DeleteObject(bmp);
    if (mem) DeleteDC(mem);
    if (dc) ReleaseDC(nullptr, dc);
  }
  bool Grab(std::vector<uint8_t>& px) override {
    BOOL ok = w == sw && h == sh ? BitBlt(mem, 0, 0, w, h, dc, 0, 0, SRCCOPY | CAPTUREBLT)
                                 : StretchBlt(mem, 0, 0, w, h, dc, 0, 0, sw, sh, SRCCOPY | CAPTUREBLT);
    if (!ok) return false;  // màn hình đang khóa
    CURSORINFO c{};
    c.cbSize = sizeof c;
    if (GetCursorInfo(&c) && (c.flags & CURSOR_SHOWING)) {
      ICONINFO i{};
      if (GetIconInfo(c.hCursor, &i)) {
        DrawIconEx(mem, MulDiv(c.ptScreenPos.x, w, sw) - (int)i.xHotspot, MulDiv(c.ptScreenPos.y, h, sh) - (int)i.yHotspot, c.hCursor, 0, 0, 0, nullptr, DI_NORMAL);
        if (i.hbmMask) DeleteObject(i.hbmMask);
        if (i.hbmColor) DeleteObject(i.hbmColor);
      }
    }
    GdiFlush();
    auto* b = static_cast<uint8_t*>(bits);
    px.assign(b, b + (size_t)w * h * 4);
    return true;
  }
};

struct Camera : Source {
  MediaCapture cap;
  MediaFrameReader reader{nullptr};
  Camera() {
    MediaCaptureInitializationSettings st;
    st.StreamingCaptureMode(StreamingCaptureMode::Video);
    st.MemoryPreference(MediaCaptureMemoryPreference::Cpu);
    cap.InitializeAsync(st).get();
    MediaFrameSource src{nullptr};
    for (auto const& kv : cap.FrameSources())
      if (kv.Value().Info().SourceKind() == MediaFrameSourceKind::Color) { src = kv.Value(); break; }
    if (!src) throw Failure{"Không tìm thấy camera màu."};
    MediaFrameFormat best{nullptr};
    auto area = [](MediaFrameFormat const& f) { return (uint64_t)f.VideoFormat().Width() * f.VideoFormat().Height(); };
    for (auto const& f : src.SupportedFormats()) {
      auto r = f.FrameRate();
      if (f.VideoFormat().Width() > 1280 || r.Denominator() == 0 || r.Numerator() / r.Denominator() < 15) continue;
      if (!best || area(f) > area(best)) best = f;
    }
    if (best) {
      try { src.SetFormatAsync(best).get(); } catch (hresult_error const&) {}  // dùng kích thước mặc định
    }
    reader = cap.CreateFrameReaderAsync(src, winrt::Windows::Media::MediaProperties::MediaEncodingSubtypes::Nv12()).get();
    if (reader.StartAsync().get() != MediaFrameReaderStartStatus::Success) throw Failure{"Camera đang được ứng dụng khác dùng."};
    std::vector<uint8_t> px;
    auto end = Clock::now() + std::chrono::seconds(10);
    while (!Grab(px)) {
      if (Clock::now() > end) throw Failure{"Camera không gửi hình."};
      if (WaitUntil(Clock::now() + std::chrono::milliseconds(50))) throw Failure{"Đã dừng trước khi camera sẵn sàng."};
    }
  }
  ~Camera() override {
    try {
      if (reader) reader.StopAsync().get();
      cap.Close();
    } catch (...) {
    }
  }
  bool Grab(std::vector<uint8_t>& px) override {
    auto f = reader.TryAcquireLatestFrame();
    auto v = f ? f.VideoMediaFrame() : nullptr;
    auto b = v ? v.SoftwareBitmap() : nullptr;
    if (!b) return false;
    b = SoftwareBitmap::Convert(b, BitmapPixelFormat::Bgra8, BitmapAlphaMode::Ignore);
    int bw = b.PixelWidth(), bh = b.PixelHeight();
    if (w == 0) {
      w = bw & ~1;
      h = bh & ~1;
    }
    if (bw < w || bh < h) return false;
    winrt::Windows::Storage::Streams::Buffer buf((uint32_t)bw * bh * 4);
    b.CopyToBuffer(buf);
    px.resize((size_t)w * h * 4);
    for (int y = 0; y < h; y++) memcpy(px.data() + (size_t)y * w * 4, buf.data() + (size_t)y * bw * 4, (size_t)w * 4);
    return true;
  }
};

struct Both : Source {
  Screen screen;
  Camera camera;
  std::vector<uint8_t> face;
  Both() {
    w = screen.w;
    h = screen.h;
  }
  bool Grab(std::vector<uint8_t>& px) override {
    camera.Grab(face);  // chưa có hình mới thì giữ hình trước
    if (!screen.Grab(px)) return false;
    DrawPip(px, w, h, face, camera.w, camera.h);
    return true;
  }
  const std::vector<uint8_t>& View(const std::vector<uint8_t>& px, int& vw, int& vh) override {
    if (face.empty()) return Source::View(px, vw, vh);
    vw = camera.w;
    vh = camera.h;
    return face;
  }
};

class Writer {
 public:
  Writer(const std::wstring& path, int w, int h, int fps, int bitrate) : w_(w), h_(h), fps_(fps) {
    com_ptr<IMFMediaType> out, in;
    check_hresult(MFCreateSinkWriterFromURL(path.c_str(), nullptr, nullptr, writer_.put()));
    check_hresult(MFCreateMediaType(out.put()));
    Common(out.get(), MFVideoFormat_H264);
    check_hresult(out->SetUINT32(MF_MT_AVG_BITRATE, (UINT32)bitrate));
    check_hresult(writer_->AddStream(out.get(), &stream_));
    check_hresult(MFCreateMediaType(in.put()));
    Common(in.get(), MFVideoFormat_RGB32);
    check_hresult(in->SetUINT32(MF_MT_DEFAULT_STRIDE, (UINT32)(w * 4)));
    check_hresult(writer_->SetInputMediaType(stream_, in.get(), nullptr));
    check_hresult(writer_->BeginWriting());
  }
  void Write(const std::vector<uint8_t>& px, int64_t t) {
    com_ptr<IMFMediaBuffer> b;
    com_ptr<IMFSample> s;
    check_hresult(MFCreateMemoryBuffer((DWORD)px.size(), b.put()));
    BYTE* p = nullptr;
    check_hresult(b->Lock(&p, nullptr, nullptr));
    memcpy(p, px.data(), px.size());
    b->Unlock();
    check_hresult(b->SetCurrentLength((DWORD)px.size()));
    check_hresult(MFCreateSample(s.put()));
    check_hresult(s->AddBuffer(b.get()));
    check_hresult(s->SetSampleTime(t));
    check_hresult(s->SetSampleDuration(10000000 / fps_));
    check_hresult(writer_->WriteSample(stream_, s.get()));
  }
  void Finish() { check_hresult(writer_->Finalize()); }

 private:
  void Common(IMFMediaType* t, const GUID& sub) {
    check_hresult(t->SetGUID(MF_MT_MAJOR_TYPE, MFMediaType_Video));
    check_hresult(t->SetGUID(MF_MT_SUBTYPE, sub));
    check_hresult(t->SetUINT32(MF_MT_INTERLACE_MODE, MFVideoInterlace_Progressive));
    check_hresult(MFSetAttributeSize(t, MF_MT_FRAME_SIZE, w_, h_));
    check_hresult(MFSetAttributeRatio(t, MF_MT_FRAME_RATE, fps_, 1));
    check_hresult(MFSetAttributeRatio(t, MF_MT_PIXEL_ASPECT_RATIO, 1, 1));
  }
  int w_, h_, fps_;
  DWORD stream_ = 0;
  com_ptr<IMFSinkWriter> writer_;
};

RecordEvent* Preview(const std::vector<uint8_t>& px, int w, int h) {
  auto* e = new RecordEvent{RecordEvent::kPreview};
  int k = std::max(1, w / 320);
  e->w = w / k;
  e->h = h / k;
  e->rgba.resize((size_t)e->w * e->h * 4);
  uint8_t* o = e->rgba.data();
  for (int y = 0; y < e->h; y++)
    for (int x = 0; x < e->w; x++, o += 4) {
      const uint8_t* p = px.data() + ((size_t)y * k * w + (size_t)x * k) * 4;
      o[0] = p[2];
      o[1] = p[1];
      o[2] = p[0];
      o[3] = 255;
    }
  return e;
}

bool DiskLow(const std::wstring& path) {
  ULARGE_INTEGER f{};
  return GetDiskFreeSpaceExW(path.substr(0, path.find_last_of(L'\\')).c_str(), &f, nullptr, nullptr) && f.QuadPart < (300ull << 20);
}

void Loop(RecordMode mode, int speed, std::wstring path, RecordCallback cb) {
  const bool screen = mode == RecordMode::kScreen;  // không dùng camera
  auto fail = [&](std::string s) {
    auto* e = new RecordEvent{RecordEvent::kError};
    e->text = std::move(s);
    cb(e);
  };
  // Windows bản N không có Media Foundation; nạp trễ nên thiếu cũng không làm hỏng ứng dụng.
  if (!LoadLibraryW(L"mfplat.dll") || !LoadLibraryW(L"mfreadwrite.dll")) return fail("Windows trên máy này thiếu Media Feature Pack nên không tạo được video.");
  bool mf = false, wrote = false;
  try {
    init_apartment(apartment_type::multi_threaded);
    check_hresult(MFStartup(MF_VERSION, MFSTARTUP_LITE));
    mf = true;
    if (DiskLow(path)) throw Failure{"Ổ đĩa còn dưới 300 MB, không đủ để quay."};
    std::unique_ptr<Source> src;
    if (screen) src = std::make_unique<Screen>();
    else if (mode == RecordMode::kBoth) src = std::make_unique<Both>();
    else src = std::make_unique<Camera>();
    // Bình thường: 15 hình/giây. Tua nhanh: video 30 hình/giây, chụp thưa đi đúng số lần.
    const int fps = speed > 1 ? 30 : 15;
    const auto gap = std::chrono::microseconds((int64_t)1000000 * speed / fps);
    Writer out(path, src->w, src->h, fps, mode == RecordMode::kCamera ? 5000000 : 6000000);
    std::vector<uint8_t> px;
    std::string note;
    int64_t skipped = 0, last = -1;
    const auto start = Clock::now();
    auto next = start, prev = start, shown = start - std::chrono::hours(1), disk = start;
    try {
      do {
        auto t = Clock::now();
        // Máy vừa ngủ dậy: bỏ khoảng trống thay vì để hình đứng.
        if (t - prev > gap + std::chrono::seconds(10)) skipped += std::chrono::duration_cast<std::chrono::microseconds>(t - prev - gap).count();
        prev = t;
        if (src->Grab(px) || !px.empty()) {
          int64_t us = std::chrono::duration_cast<std::chrono::microseconds>(t - start).count() - skipped;
          int64_t pts = std::max(us * 10 / speed, last + 1);
          out.Write(px, pts);
          last = pts;
          if (!wrote) cb(new RecordEvent{RecordEvent::kStarted});
          wrote = true;
          if (!screen && t - shown >= std::chrono::seconds(1)) {
            int vw = 0, vh = 0;
            const auto& v = src->View(px, vw, vh);
            cb(Preview(v, vw, vh));
            shown = t;
          }
        }
        if (t - disk > std::chrono::seconds(20)) {
          disk = t;
          if (DiskLow(path)) {
            note = "Ổ đĩa sắp đầy nên đã tự dừng quay.";
            break;
          }
        }
        next += gap;
        if (next < Clock::now()) next = Clock::now();
      } while (!WaitUntil(next));
    } catch (hresult_error const&) {
      if (!wrote) throw;
      note = "Quay bị ngắt giữa chừng, phần đã quay vẫn được lưu.";
    }
    if (!wrote) throw Failure{"Chưa quay được hình nào."};
    out.Finish();
    auto* e = new RecordEvent{RecordEvent::kDone};
    e->text = to_string(path);
    e->note = note;
    cb(e);
  } catch (Failure const& f) {
    DeleteFileW(path.c_str());
    fail(f.why);
  } catch (hresult_error const& e) {
    DeleteFileW(path.c_str());
    fail(!screen && e.code() == HRESULT_FROM_WIN32(ERROR_ACCESS_DENIED) ? "Windows đang chặn camera (Cài đặt Windows → Quyền riêng tư → Camera)."
                                                                          : "Không quay được: " + to_string(e.message()));
  } catch (...) {
    DeleteFileW(path.c_str());
    fail("Không quay được.");
  }
  if (mf) MFShutdown();
}
}  // namespace

void RecordStart(RecordMode mode, int speed, const std::wstring& path, RecordCallback cb) {
  RecordStop(true);
  stopping = false;
  worker = std::thread(Loop, mode, speed, path, cb);
}

void RecordStop(bool wait) {
  {
    std::lock_guard<std::mutex> l(mu);
    stopping = true;
  }
  cv.notify_all();
  if (wait && worker.joinable()) worker.join();
}
