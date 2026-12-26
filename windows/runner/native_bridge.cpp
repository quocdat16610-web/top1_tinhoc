#include "native_bridge.h"

#include <dwmapi.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <shlobj.h>

#include <algorithm>
#include <chrono>
#include <map>

#include "camera_face.h"
#include "recorder.h"
#include "resource.h"

#pragma comment(lib, "version.lib")
#pragma comment(lib, "advapi32.lib")
#pragma comment(lib, "shell32.lib")
#pragma comment(lib, "ole32.lib")

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

namespace {

HWND g_window = nullptr;

std::string Utf8(const std::wstring& w) {
  if (w.empty()) return {};
  int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), nullptr, 0, nullptr, nullptr);
  std::string s(n, 0);
  WideCharToMultiByte(CP_UTF8, 0, w.data(), (int)w.size(), s.data(), n, nullptr, nullptr);
  return s;
}

std::wstring Wide(const std::string& s) {
  if (s.empty()) return {};
  int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), nullptr, 0);
  std::wstring w(n, 0);
  MultiByteToWideChar(CP_UTF8, 0, s.data(), (int)s.size(), w.data(), n);
  return w;
}

std::wstring Lower(std::wstring s) {
  if (!s.empty()) CharLowerBuffW(s.data(), (DWORD)s.size());
  return s;
}

std::wstring PathOfPid(DWORD pid) {
  HANDLE h = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
  if (!h) return {};
  wchar_t b[1024];
  DWORD n = 1024;
  std::wstring r;
  if (QueryFullProcessImageNameW(h, 0, b, &n)) r.assign(b, n);
  CloseHandle(h);
  return r;
}

std::wstring FileOf(const std::wstring& p) {
  return Lower(p.substr(p.find_last_of(L'\\') + 1));
}

// Ứng dụng UWP nằm trong khung của ApplicationFrameHost: tìm cửa sổ thật bên trong.
std::wstring PathOfWindow(HWND w) {
  DWORD pid = 0;
  GetWindowThreadProcessId(w, &pid);
  std::wstring p = PathOfPid(pid);
  if (FileOf(p) == L"applicationframehost.exe") {
    struct Ctx { DWORD host, found; } c{pid, 0};
    EnumChildWindows(w, [](HWND h, LPARAM l) -> BOOL {
      auto* x = reinterpret_cast<Ctx*>(l);
      DWORD q = 0;
      GetWindowThreadProcessId(h, &q);
      if (q != x->host) { x->found = q; return FALSE; }
      return TRUE;
    }, reinterpret_cast<LPARAM>(&c));
    p = c.found ? PathOfPid(c.found) : L"";
  }
  return p;
}

// Hệ thống, bảo mật, trợ năng, liên kết điện thoại và chính ứng dụng này không bao giờ bị khóa.
bool Protected(const std::wstring& path) {
  if (path.empty()) return true;
  static const std::wstring win = [] {
    wchar_t b[MAX_PATH];
    UINT n = GetWindowsDirectoryW(b, MAX_PATH);
    return Lower(std::wstring(b, n)) + L"\\";
  }();
  static const std::wstring self = [] {
    wchar_t b[MAX_PATH];
    DWORD n = GetModuleFileNameW(nullptr, b, MAX_PATH);
    return FileOf(std::wstring(b, n));
  }();
  static const std::set<std::wstring> names = {
      L"explorer.exe", L"taskmgr.exe", L"phoneexperiencehost.exe", L"yourphone.exe", L"systemsettings.exe",
      L"securityhealthsystray.exe", L"sechealthui.exe", L"msmpeng.exe", L"textinputhost.exe", L"shellexperiencehost.exe",
      L"startmenuexperiencehost.exe", L"searchhost.exe", L"lockapp.exe", L"nvda.exe", L"jfw.exe", L"unikeynt.exe", L"evkey64.exe"};
  std::wstring p = Lower(path), f = FileOf(p);
  return p.rfind(win, 0) == 0 || f == self || names.count(f) > 0;
}

std::wstring NameOf(const std::wstring& path) {
  DWORD dummy, n = GetFileVersionInfoSizeW(path.c_str(), &dummy);
  if (n) {
    std::vector<char> b(n);
    struct Lang { WORD l, c; } *lang = nullptr;
    UINT len = 0;
    if (GetFileVersionInfoW(path.c_str(), 0, n, b.data()) &&
        VerQueryValueW(b.data(), L"\\VarFileInfo\\Translation", reinterpret_cast<void**>(&lang), &len) && len >= sizeof(Lang)) {
      wchar_t q[64];
      swprintf_s(q, L"\\StringFileInfo\\%04x%04x\\FileDescription", lang->l, lang->c);
      wchar_t* v = nullptr;
      if (VerQueryValueW(b.data(), q, reinterpret_cast<void**>(&v), &len) && v && *v) return v;
    }
  }
  return path.substr(path.find_last_of(L'\\') + 1);
}

// Ứng dụng có đang dùng micro không (Windows tự ghi lại cho mục Quyền riêng tư).
// Nếu có thì rất có thể đang trong cuộc gọi, nên không thu nhỏ.
bool UsingMic(const std::wstring& path) {
  const std::wstring base = L"Software\\Microsoft\\Windows\\CurrentVersion\\CapabilityAccessManager\\ConsentStore\\microphone";
  std::wstring key, low = Lower(path);
  size_t i = low.find(L"\\windowsapps\\");
  if (i != std::wstring::npos) {
    std::wstring d = path.substr(i + 13);
    d = d.substr(0, d.find(L'\\'));
    key = base + L"\\" + d.substr(0, d.find(L'_')) + d.substr(d.find_last_of(L'_') == std::wstring::npos ? d.size() : d.find_last_of(L'_'));
  } else {
    std::wstring d = path;
    std::replace(d.begin(), d.end(), L'\\', L'#');
    key = base + L"\\NonPackaged\\" + d;
  }
  ULONGLONG a = 0, b = 0;
  DWORD n = sizeof a;
  if (RegGetValueW(HKEY_CURRENT_USER, key.c_str(), L"LastUsedTimeStart", RRF_RT_REG_QWORD, nullptr, &a, &n) != ERROR_SUCCESS) return false;
  n = sizeof b;
  if (RegGetValueW(HKEY_CURRENT_USER, key.c_str(), L"LastUsedTimeStop", RRF_RT_REG_QWORD, nullptr, &b, &n) != ERROR_SUCCESS) return false;
  return a != 0 && b == 0;
}

bool Calls(const std::string& exe) {
  static const char* k[] = {"zalo", "messenger", "teams", "skype", "zoom", "discord", "telegram", "whatsapp", "viber", "webex", "line.exe", "slack"};
  return std::any_of(std::begin(k), std::end(k), [&](const char* x) { return exe.find(x) != std::string::npos; });
}

int64_t NowMs() {
  return std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::system_clock::now().time_since_epoch()).count();
}

const EncodableValue* Get(const EncodableMap& m, const char* k) {
  auto i = m.find(EncodableValue(k));
  return i == m.end() ? nullptr : &i->second;
}

int64_t Int(const EncodableValue* v) {
  return v && (std::holds_alternative<int32_t>(*v) || std::holds_alternative<int64_t>(*v)) ? v->LongValue() : 0;
}

bool Bool(const EncodableValue* v) { return v && std::holds_alternative<bool>(*v) && std::get<bool>(*v); }

EncodableList ListApps() {
  std::map<std::string, std::string> found;
  EnumWindows([](HWND w, LPARAM l) -> BOOL {
    int cloaked = 0;
    DwmGetWindowAttribute(w, DWMWA_CLOAKED, &cloaked, sizeof cloaked);
    if (!IsWindowVisible(w) || cloaked || GetWindow(w, GW_OWNER) || GetWindowTextLengthW(w) == 0 || (GetWindowLongPtrW(w, GWL_EXSTYLE) & WS_EX_TOOLWINDOW)) return TRUE;
    std::wstring p = PathOfWindow(w);
    if (!Protected(p)) (*reinterpret_cast<std::map<std::string, std::string>*>(l))[Utf8(FileOf(p))] = Utf8(NameOf(p));
    return TRUE;
  }, reinterpret_cast<LPARAM>(&found));
  EncodableList out;
  for (auto& [id, name] : found)
    out.push_back(EncodableValue(EncodableMap{{EncodableValue("id"), EncodableValue(id)}, {EncodableValue("name"), EncodableValue(name)}, {EncodableValue("calls"), EncodableValue(Calls(id))}}));
  return out;
}

// Tên ứng dụng đang ở trước, chỉ khi nó nằm trong danh sách đã chọn và không đang dùng micro.
std::string FrontIn(const std::set<std::string>& apps, HWND self) {
  HWND f = GetForegroundWindow();
  if (!f || f == self) return {};
  f = GetAncestor(f, GA_ROOTOWNER);
  std::wstring p = PathOfWindow(f);
  if (Protected(p) || !apps.count(Utf8(FileOf(p))) || UsingMic(p)) return {};
  return Utf8(NameOf(p));
}

NOTIFYICONDATAW TrayIcon(HWND w) {
  NOTIFYICONDATAW d{};
  d.cbSize = sizeof d;
  d.hWnd = w;
  d.uID = 13;
  return d;
}

void OnFace(int state, int percent, const char* error) {
  PostMessageW(g_window, NativeBridge::kCameraMessage, (WPARAM)(state < 0 ? 1000 : state * 200 + percent),
               reinterpret_cast<LPARAM>(error ? new std::string(error) : nullptr));
}

void OnRecordEvent(RecordEvent* e) {
  if (!PostMessageW(g_window, NativeBridge::kRecordMessage, 0, reinterpret_cast<LPARAM>(e))) delete e;
}

// <Video của người dùng>\HocTap13Ngay\HocTap_<ngày giờ>_<loại>_x<tốc độ>.mp4
std::wstring VideoPath(RecordMode mode, int speed) {
  PWSTR p = nullptr;
  std::wstring d;
  if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_Videos, KF_FLAG_CREATE, nullptr, &p))) d = p;
  CoTaskMemFree(p);
  if (d.empty()) return {};
  d += L"\\HocTap13Ngay";
  if (!CreateDirectoryW(d.c_str(), nullptr) && GetLastError() != ERROR_ALREADY_EXISTS) return {};
  SYSTEMTIME t;
  GetLocalTime(&t);
  wchar_t n[128];
  swprintf_s(n, L"\\HocTap_%04d-%02d-%02d_%02d-%02d-%02d_%s_x%d.mp4", t.wYear, t.wMonth, t.wDay, t.wHour, t.wMinute, t.wSecond, mode == RecordMode::kScreen ? L"manhinh" : mode == RecordMode::kBoth ? L"manhinh-camera" : L"camera", speed);
  return d + n;
}

}  // namespace

NativeBridge::NativeBridge(flutter::BinaryMessenger* messenger, HWND window) : window_(window) {
  g_window = window;
  channel_ = std::make_unique<flutter::MethodChannel<EncodableValue>>(messenger, "hoctap13/native", &flutter::StandardMethodCodec::GetInstance());
  channel_->SetMethodCallHandler([this](const auto& c, auto r) { Handle(c, std::move(r)); });
  SetTimer(window_, kTimer, 700, nullptr);
}

NativeBridge::~NativeBridge() {
  KillTimer(window_, kTimer);
  if (balloon_) {
    auto d = TrayIcon(window_);
    Shell_NotifyIconW(NIM_DELETE, &d);
  }
  CameraFaceStop();
  RecordStop(true);
}

void NativeBridge::Emit(const char* name, EncodableMap args) {
  channel_->InvokeMethod(name, std::make_unique<EncodableValue>(std::move(args)));
}

void NativeBridge::Handle(const flutter::MethodCall<EncodableValue>& call, std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
  const auto& m = call.method_name();
  if (m == "apps") {
    result->Success(EncodableValue(ListApps()));
  } else if (m == "permissions") {
    result->Success(EncodableValue(EncodableMap{}));
  } else if (m == "focus") {
    const auto* a = std::get_if<EncodableMap>(call.arguments());
    if (!a) return result->Error("args", "Thiếu dữ liệu");
    on_ = Bool(Get(*a, "on"));
    suspended_ = Bool(Get(*a, "suspended"));
    apps_.clear();
    deadlines_.clear();
    if (auto* v = Get(*a, "apps"); v && std::holds_alternative<EncodableList>(*v))
      for (auto& x : std::get<EncodableList>(*v))
        if (auto* s = std::get_if<std::string>(&x)) apps_.insert(*s);
    if (auto* v = Get(*a, "deadlines"); v && std::holds_alternative<EncodableList>(*v))
      for (auto& x : std::get<EncodableList>(*v))
        if (auto* d = std::get_if<EncodableMap>(&x)) deadlines_.push_back({"", Int(Get(*d, "at")), Int(Get(*d, "until"))});
    result->Success();
  } else if (m == "front") {
    std::set<std::string> want;
    if (const auto* a = std::get_if<EncodableMap>(call.arguments()))
      if (auto* v = Get(*a, "apps"); v && std::holds_alternative<EncodableList>(*v))
        for (auto& x : std::get<EncodableList>(*v))
          if (auto* s = std::get_if<std::string>(&x)) want.insert(*s);
    std::string name = FrontIn(want, window_);
    result->Success(name.empty() ? EncodableValue() : EncodableValue(name));
  } else if (m == "nudge") {
    if (const auto* a = std::get_if<EncodableMap>(call.arguments()))
      if (auto* v = Get(*a, "text"); v && std::holds_alternative<std::string>(*v)) Nudge(std::get<std::string>(*v));
    result->Success();
  } else if (m == "recordStart") {
    const auto* a = std::get_if<EncodableMap>(call.arguments());
    const auto* k = a ? Get(*a, "kind") : nullptr;
    std::string kind = k && std::holds_alternative<std::string>(*k) ? std::get<std::string>(*k) : "";
    RecordMode mode = kind == "screen" ? RecordMode::kScreen : kind == "both" ? RecordMode::kBoth : RecordMode::kCamera;
    int speed = a ? (int)std::clamp<int64_t>(Int(Get(*a, "speed")), 1, 1000) : 1;
    std::wstring path = VideoPath(mode, speed);
    if (path.empty()) return result->Success(EncodableValue("Không tạo được thư mục Video\\HocTap13Ngay."));
    RecordStart(mode, speed, path, OnRecordEvent);
    result->Success();
  } else if (m == "recordStop") {
    RecordStop(false);
    result->Success();
  } else if (m == "openVideo") {
    const auto* a = std::get_if<EncodableMap>(call.arguments());
    const auto* v = a ? Get(*a, "path") : nullptr;
    std::wstring p = v && std::holds_alternative<std::string>(*v) ? Wide(std::get<std::string>(*v)) : L"";
    if (p.size() < 4 || Lower(p.substr(p.size() - 4)) != L".mp4" || GetFileAttributesW(p.c_str()) == INVALID_FILE_ATTRIBUTES)
      return result->Success(EncodableValue("Không tìm thấy tệp video, có thể bạn đã chuyển hoặc xóa."));
    if ((INT_PTR)ShellExecuteW(window_, L"open", p.c_str(), nullptr, nullptr, SW_SHOWNORMAL) <= 32) return result->Success(EncodableValue("Không mở được video: " + Utf8(p)));
    result->Success();
  } else if (m == "cameraStart") {
    CameraFaceStart(OnFace);
    result->Success();
  } else if (m == "cameraStop") {
    CameraFaceStop();
    result->Success();
  } else {
    result->NotImplemented();
  }
}

bool NativeBridge::LockActive() const {
  if (!on_ || suspended_) return false;
  int64_t t = NowMs();
  return std::any_of(deadlines_.begin(), deadlines_.end(), [t](const Deadline& d) { return d.at <= t && t < d.until; });
}

// Thông báo của Windows ở góc màn hình; không giành cửa sổ, không thu nhỏ gì.
void NativeBridge::Nudge(const std::string& text) {
  auto d = TrayIcon(window_);
  Shell_NotifyIconW(NIM_DELETE, &d);
  d.uFlags = NIF_ICON | NIF_TIP | NIF_INFO;
  d.hIcon = LoadIconW(GetModuleHandleW(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON));
  d.dwInfoFlags = NIIF_INFO;
  wcsncpy_s(d.szTip, L"Học Tập 13 Ngày", _TRUNCATE);
  wcsncpy_s(d.szInfoTitle, L"Nhắc nhẹ", _TRUNCATE);
  wcsncpy_s(d.szInfo, Wide(text).c_str(), _TRUNCATE);
  Shell_NotifyIconW(NIM_ADD, &d);
  FlashWindow(window_, TRUE);
  balloon_ = GetTickCount64();
}

void NativeBridge::Tick() {
  if (balloon_ && GetTickCount64() - balloon_ > 20000) {
    auto d = TrayIcon(window_);
    Shell_NotifyIconW(NIM_DELETE, &d);
    balloon_ = 0;
  }
  auto args = [](const std::string& id, const std::string& name, const char* why) {
    EncodableMap m{{EncodableValue("app"), EncodableValue(id)}, {EncodableValue("name"), EncodableValue(name)}};
    if (why) m[EncodableValue("why")] = EncodableValue(why);
    return m;
  };
  if (!LockActive()) {
    pending_ = reported_ = nullptr;
    return;
  }
  // Chỉ báo "đã khóa" khi cửa sổ thật sự đã thu nhỏ.
  if (pending_) {
    if (!IsWindow(pending_) || IsIconic(pending_)) {
      Emit("blocked", args(pending_app_, pending_name_, nullptr));
      pending_ = nullptr;
      if (IsIconic(window_)) ShowWindow(window_, SW_RESTORE);
      SetForegroundWindow(window_);
    } else if (++tries_ >= 3) {
      if (reported_ != pending_) Emit("blockFailed", args(pending_app_, pending_name_, "Windows không cho thu nhỏ cửa sổ này (có thể nó chạy bằng quyền quản trị)"));
      reported_ = pending_;
      pending_ = nullptr;
    } else {
      ShowWindowAsync(pending_, SW_MINIMIZE);
    }
    return;
  }
  HWND f = GetForegroundWindow();
  if (!f || f == window_) return;
  f = GetAncestor(f, GA_ROOTOWNER);
  std::wstring p = PathOfWindow(f);
  if (Protected(p)) return;
  std::string id = Utf8(FileOf(p));
  if (!apps_.count(id)) return;
  if (UsingMic(p)) {
    if (reported_ != f) Emit("blockFailed", args(id, Utf8(NameOf(p)), "ứng dụng đang dùng micro, có thể bạn đang gọi, nên được để yên"));
    reported_ = f;
    return;
  }
  pending_ = f;
  tries_ = 0;
  pending_app_ = id;
  pending_name_ = Utf8(NameOf(p));
  ShowWindowAsync(f, SW_MINIMIZE);
}

void NativeBridge::OnRecord(LPARAM l) {
  std::unique_ptr<RecordEvent> e(reinterpret_cast<RecordEvent*>(l));
  auto kv = [](const char* k, auto v) { return std::pair<const EncodableValue, EncodableValue>(EncodableValue(k), EncodableValue(v)); };
  switch (e->state) {
    case RecordEvent::kStarted: return Emit("record", {kv("state", "started")});
    case RecordEvent::kPreview: return Emit("record", {kv("state", "preview"), kv("w", e->w), kv("h", e->h), kv("rgba", std::move(e->rgba))});
    case RecordEvent::kError: return Emit("record", {kv("state", "error"), kv("message", e->text)});
    case RecordEvent::kDone: {
      EncodableMap m{kv("state", "done"), kv("path", e->text)};
      if (!e->note.empty()) m.insert(kv("note", e->note));
      return Emit("record", std::move(m));
    }
  }
}

void NativeBridge::OnCamera(WPARAM w, LPARAM l) {
  std::unique_ptr<std::string> err(reinterpret_cast<std::string*>(l));
  if (err) return Emit("cameraError", {{EncodableValue("message"), EncodableValue(*err)}});
  if (w >= 1000) return;
  Emit("face", {{EncodableValue("state"), EncodableValue(w >= 200 ? "face" : "none")}, {EncodableValue("confidence"), EncodableValue((double)(w % 200) / 100)}});
}
