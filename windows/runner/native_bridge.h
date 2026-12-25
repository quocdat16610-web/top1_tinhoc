#pragma once
#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>
#include <set>
#include <string>
#include <vector>

// Cầu nối Dart ↔ Windows: liệt kê ứng dụng, thu nhỏ ứng dụng bị khóa, camera.
class NativeBridge {
 public:
  static constexpr UINT kCameraMessage = WM_APP + 13;
  static constexpr UINT kRecordMessage = WM_APP + 14;
  static constexpr UINT_PTR kTimer = 0x4854;

  NativeBridge(flutter::BinaryMessenger* messenger, HWND window);
  ~NativeBridge();
  void Tick();
  void Nudge(const std::string& text);
  void OnCamera(WPARAM w, LPARAM l);
  void OnRecord(LPARAM l);

 private:
  struct Deadline {
    std::string title;
    int64_t at, until;
  };
  void Handle(const flutter::MethodCall<flutter::EncodableValue>& call,
              std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>> result);
  void Emit(const char* name, flutter::EncodableMap args);
  bool LockActive() const;

  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
  HWND window_;
  ULONGLONG balloon_ = 0;
  bool on_ = false, suspended_ = false;
  std::set<std::string> apps_;
  std::vector<Deadline> deadlines_;
  HWND pending_ = nullptr, reported_ = nullptr;
  int tries_ = 0;
  std::string pending_app_, pending_name_;
};
