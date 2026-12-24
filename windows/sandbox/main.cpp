// cpp_sandbox.exe: biên dịch và chạy một chương trình C++ với quyền tối thiểu.
//
//   cpp_sandbox selftest
//   cpp_sandbox compile <g++.exe> <thư mục>
//   cpp_sandbox run <thư mục> <ms> <MB> <byte đầu ra tối đa>
//
// Kết quả là một dòng JSON ở stdout. Nếu không dựng được AppContainer thì trả về
// "sandbox" và KHÔNG chạy mã; không có đường dự phòng chạy với quyền đầy đủ.
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <aclapi.h>
#include <sddl.h>
#include <userenv.h>

#include <cstdio>
#include <string>
#include <vector>

using std::string;
using std::wstring;

namespace {

string Utf8(const wstring& w) {
  if (w.empty()) return {};
  int n = WideCharToMultiByte(CP_UTF8, 0, w.c_str(), (int)w.size(), nullptr, 0, nullptr, nullptr);
  string s(n, 0);
  WideCharToMultiByte(CP_UTF8, 0, w.c_str(), (int)w.size(), s.data(), n, nullptr, nullptr);
  return s;
}

string Escape(const string& s) {
  string o;
  for (unsigned char c : s) {
    if (c == '"' || c == '\\') { o += '\\'; o += (char)c; }
    else if (c < 32) o += ' ';
    else o += (char)c;
  }
  return o;
}

int Emit(const char* status, unsigned long long ms = 0, unsigned long long kb = 0, const string& err = "") {
  printf("{\"status\":\"%s\",\"ms\":%llu,\"kb\":%llu,\"err\":\"%s\"}\n", status, ms, kb, Escape(err).c_str());
  fflush(stdout);
  return 0;
}

string Win(const char* what, DWORD e = GetLastError()) {
  char b[160];
  sprintf_s(b, "%s (mã lỗi Windows %lu)", what, e);
  return b;
}

struct Handle {
  HANDLE h = nullptr;
  Handle() = default;
  explicit Handle(HANDLE x) : h(x == INVALID_HANDLE_VALUE ? nullptr : x) {}
  ~Handle() { if (h) CloseHandle(h); }
  Handle(const Handle&) = delete;
  Handle& operator=(const Handle&) = delete;
};

HANDLE OpenInherit(const wstring& path, bool write) {
  SECURITY_ATTRIBUTES sa{sizeof sa, nullptr, TRUE};
  return CreateFileW(path.c_str(), write ? GENERIC_WRITE : GENERIC_READ, FILE_SHARE_READ | (write ? 0 : FILE_SHARE_WRITE), &sa,
                     write ? CREATE_ALWAYS : OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
}

struct Job {
  Handle job, port;
  bool Create(DWORD procs, SIZE_T mem, string& err) {
    job.h = CreateJobObjectW(nullptr, nullptr);
    port.h = CreateIoCompletionPort(INVALID_HANDLE_VALUE, nullptr, 0, 1);
    if (!job.h || !port.h) { err = Win("Không tạo được Job Object"); return false; }
    JOBOBJECT_EXTENDED_LIMIT_INFORMATION li{};
    li.BasicLimitInformation.LimitFlags = JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE | JOB_OBJECT_LIMIT_ACTIVE_PROCESS |
                                          JOB_OBJECT_LIMIT_DIE_ON_UNHANDLED_EXCEPTION | JOB_OBJECT_LIMIT_JOB_MEMORY;
    li.BasicLimitInformation.ActiveProcessLimit = procs;
    li.JobMemoryLimit = mem;
    if (!SetInformationJobObject(job.h, JobObjectExtendedLimitInformation, &li, sizeof li)) { err = Win("Không đặt được giới hạn"); return false; }
    JOBOBJECT_BASIC_UI_RESTRICTIONS ui{JOB_OBJECT_UILIMIT_ALL};
    if (!SetInformationJobObject(job.h, JobObjectBasicUIRestrictions, &ui, sizeof ui)) { err = Win("Không đặt được giới hạn giao diện"); return false; }
    JOBOBJECT_ASSOCIATE_COMPLETION_PORT cp{job.h, port.h};
    if (!SetInformationJobObject(job.h, JobObjectAssociateCompletionPortInformation, &cp, sizeof cp)) { err = Win("Không theo dõi được Job Object"); return false; }
    return true;
  }
  bool HitMemoryLimit() {
    DWORD msg; ULONG_PTR key; LPOVERLAPPED ov; bool hit = false;
    while (GetQueuedCompletionStatus(port.h, &msg, &key, &ov, 0)) hit |= msg == JOB_OBJECT_MSG_JOB_MEMORY_LIMIT || msg == JOB_OBJECT_MSG_PROCESS_MEMORY_LIMIT;
    return hit;
  }
  unsigned long long PeakKb() {
    JOBOBJECT_EXTENDED_LIMIT_INFORMATION li{};
    QueryInformationJobObject(job.h, JobObjectExtendedLimitInformation, &li, sizeof li, nullptr);
    return li.PeakJobMemoryUsed / 1024;
  }
  unsigned long long CpuMs() {
    JOBOBJECT_BASIC_ACCOUNTING_INFORMATION a{};
    QueryInformationJobObject(job.h, JobObjectBasicAccountingInformation, &a, sizeof a, nullptr);
    return (a.TotalUserTime.QuadPart + a.TotalKernelTime.QuadPart) / 10000;
  }
};

PSID ContainerSid(string& err) {
  PSID sid = nullptr;
  const wchar_t* name = L"HocTap13Ngay.Cham";
  HRESULT hr = CreateAppContainerProfile(name, L"Học Tập 13 Ngày - chấm bài", L"Hộp cát chạy bài C++, không có mạng", nullptr, 0, &sid);
  if (hr == HRESULT_FROM_WIN32(ERROR_ALREADY_EXISTS)) hr = DeriveAppContainerSidFromAppContainerName(name, &sid);
  if (FAILED(hr)) { err = Win("Không tạo được AppContainer", (DWORD)hr); return nullptr; }
  return sid;
}

// Chỉ cho AppContainer đọc và thực thi trong thư mục chấm; không cho ghi.
bool Grant(const wstring& dir, PSID sid, string& err) {
  PACL old = nullptr, acl = nullptr;
  PSECURITY_DESCRIPTOR sd = nullptr;
  DWORD e = GetNamedSecurityInfoW(dir.c_str(), SE_FILE_OBJECT, DACL_SECURITY_INFORMATION, nullptr, nullptr, &old, nullptr, &sd);
  if (e == ERROR_SUCCESS) {
    EXPLICIT_ACCESSW ea{};
    ea.grfAccessPermissions = GENERIC_READ | GENERIC_EXECUTE;
    ea.grfAccessMode = SET_ACCESS;
    ea.grfInheritance = SUB_CONTAINERS_AND_OBJECTS_INHERIT;
    ea.Trustee.TrusteeForm = TRUSTEE_IS_SID;
    ea.Trustee.TrusteeType = TRUSTEE_IS_WELL_KNOWN_GROUP;
    ea.Trustee.ptstrName = (LPWSTR)sid;
    e = SetEntriesInAclW(1, &ea, old, &acl);
  }
  if (e == ERROR_SUCCESS) e = SetNamedSecurityInfoW((LPWSTR)dir.c_str(), SE_FILE_OBJECT, DACL_SECURITY_INFORMATION, nullptr, nullptr, acl, nullptr);
  if (acl) LocalFree(acl);
  if (sd) LocalFree(sd);
  if (e != ERROR_SUCCESS) { err = Win("Không cấp được quyền thư mục chấm", e); return false; }
  return true;
}

struct Outcome {
  string status, err;
  unsigned long long ms = 0, kb = 0;
  DWORD code = 0;
};

string ExitReason(DWORD c) {
  char b[96];
  switch (c) {
    case 0xC0000005: return "Truy cập bộ nhớ không hợp lệ (chỉ số ngoài mảng hoặc con trỏ sai).";
    case 0xC00000FD: return "Tràn ngăn xếp (đệ quy quá sâu hoặc mảng cục bộ quá lớn).";
    case 0xC0000094: return "Chia cho 0.";
    case 0xC0000135: return "Thiếu thư viện khi khởi động chương trình.";
    case 3: return "Chương trình tự hủy (abort), thường do ngoại lệ không được bắt.";
  }
  sprintf_s(b, "Chương trình thoát với mã %ld (0x%08lX).", (long)c, c);
  return b;
}

// Chạy exe trong AppContainer với stdin/stdout/stderr là tệp của tiến trình trợ giúp.
Outcome RunContained(const wstring& dir, const wstring& exe, const wstring& args, DWORD tl, SIZE_T memMb, unsigned long long maxOut) {
  Outcome o;
  o.status = "sandbox";
  PSID sid = ContainerSid(o.err);
  if (!sid) return o;
  struct SidFree { PSID s; ~SidFree() { FreeSid(s); } } sf{sid};
  if (!Grant(dir, sid, o.err)) return o;

  Handle in(OpenInherit(dir + L"\\in.txt", false)), out(OpenInherit(dir + L"\\out.txt", true)), er(OpenInherit(dir + L"\\err.txt", true));
  if (!in.h || !out.h || !er.h) { o.err = Win("Không mở được tệp vào/ra"); return o; }

  Job job;
  if (!job.Create(1, memMb << 20, o.err)) return o;

  SECURITY_CAPABILITIES sc{};
  sc.AppContainerSid = sid;  // không khả năng nào: không mạng, không thư viện cá nhân
  HANDLE inherit[] = {in.h, out.h, er.h};
  DWORD child = PROCESS_CREATION_CHILD_PROCESS_RESTRICTED;
  SIZE_T n = 0;
  InitializeProcThreadAttributeList(nullptr, 3, 0, &n);
  std::vector<char> buf(n);
  auto al = (LPPROC_THREAD_ATTRIBUTE_LIST)buf.data();
  if (!InitializeProcThreadAttributeList(al, 3, 0, &n) ||
      !UpdateProcThreadAttribute(al, 0, PROC_THREAD_ATTRIBUTE_SECURITY_CAPABILITIES, &sc, sizeof sc, nullptr, nullptr) ||
      !UpdateProcThreadAttribute(al, 0, PROC_THREAD_ATTRIBUTE_HANDLE_LIST, inherit, sizeof inherit, nullptr, nullptr) ||
      !UpdateProcThreadAttribute(al, 0, PROC_THREAD_ATTRIBUTE_CHILD_PROCESS_POLICY, &child, sizeof child, nullptr, nullptr)) {
    o.err = Win("Không đặt được thuộc tính cách ly");
    return o;
  }
  STARTUPINFOEXW si{};
  si.StartupInfo.cb = sizeof si;
  si.StartupInfo.dwFlags = STARTF_USESTDHANDLES;
  si.StartupInfo.hStdInput = in.h;
  si.StartupInfo.hStdOutput = out.h;
  si.StartupInfo.hStdError = er.h;
  si.lpAttributeList = al;

  wchar_t root[MAX_PATH] = L"C:\\Windows";
  GetWindowsDirectoryW(root, MAX_PATH);
  // Môi trường tối thiểu: không để lộ biến môi trường của người dùng. Windows đòi LOCALAPPDATA
  // khi tạo AppContainer rồi tự đổi nó sang thư mục riêng của hộp cát.
  wchar_t local[MAX_PATH] = L"";
  GetEnvironmentVariableW(L"LOCALAPPDATA", local, MAX_PATH);
  wstring env;
  for (const wstring& v : {wstring(L"LOCALAPPDATA=") + local, wstring(L"PATH=") + root + L"\\System32", wstring(L"SystemRoot=") + root, L"TEMP=" + dir, L"TMP=" + dir}) {
    env += v;
    env += L'\0';
  }
  env += L'\0';

  wstring cmd = L"\"" + exe + L"\"" + args;
  PROCESS_INFORMATION pi{};
  BOOL ok = CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, TRUE,
                           CREATE_SUSPENDED | DETACHED_PROCESS | EXTENDED_STARTUPINFO_PRESENT | CREATE_UNICODE_ENVIRONMENT,
                           env.data(), dir.c_str(), &si.StartupInfo, &pi);
  DWORD ce = GetLastError();
  DeleteProcThreadAttributeList(al);
  if (!ok) { o.err = Win("Không khởi động được chương trình trong AppContainer", ce); return o; }
  Handle proc(pi.hProcess), th(pi.hThread);

  // Kiểm tra lại: tiến trình phải thật sự ở trong AppContainer rồi mới cho chạy.
  HANDLE tok = nullptr;
  DWORD isAc = 0, len = 0;
  if (OpenProcessToken(proc.h, TOKEN_QUERY, &tok)) {
    GetTokenInformation(tok, TokenIsAppContainer, &isAc, sizeof isAc, &len);
    CloseHandle(tok);
  }
  if (!isAc || !AssignProcessToJobObject(job.job.h, proc.h)) {
    o.err = isAc ? Win("Không đưa được chương trình vào Job Object") : "Tiến trình không nằm trong AppContainer";
    TerminateProcess(proc.h, 1);
    return o;
  }
  SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOGPFAULTERRORBOX);
  ULONGLONG t0 = GetTickCount64();
  ResumeThread(th.h);
  bool tle = false, ole = false;
  while (WaitForSingleObject(proc.h, 5) == WAIT_TIMEOUT) {
    LARGE_INTEGER a{}, b{};
    GetFileSizeEx(out.h, &a);
    GetFileSizeEx(er.h, &b);
    if ((unsigned long long)(a.QuadPart + b.QuadPart) > maxOut) ole = true;
    if (job.CpuMs() > tl || GetTickCount64() - t0 > (ULONGLONG)tl * 2 + 1500) tle = true;
    if (tle || ole) {
      TerminateJobObject(job.job.h, 1);
      WaitForSingleObject(proc.h, 5000);
      break;
    }
  }
  GetExitCodeProcess(proc.h, &o.code);
  LARGE_INTEGER sz{};
  GetFileSizeEx(out.h, &sz);
  o.ms = job.CpuMs();
  o.kb = job.PeakKb();
  bool mem = job.HitMemoryLimit();
  if (ole || (unsigned long long)sz.QuadPart > maxOut) { o.status = "ole"; o.err = "In ra quá nhiều dữ liệu."; }
  else if (tle || o.ms > tl) o.status = "tle";
  else if (o.code != 0 && mem) { o.status = "mle"; o.err = "Dùng quá giới hạn bộ nhớ."; }
  else if (o.code != 0) { o.status = "re"; o.err = ExitReason(o.code); }
  else o.status = "ok";
  return o;
}

int Compile(const wstring& gpp, const wstring& dir) {
  string err;
  Job job;
  if (!job.Create(12, (SIZE_T)2048 << 20, err)) return Emit("sandbox", 0, 0, err);
  Handle nul(OpenInherit(L"NUL", false)), log(OpenInherit(dir + L"\\compile.txt", true));
  if (!log.h) return Emit("sandbox", 0, 0, Win("Không ghi được thư mục chấm"));
  SetEnvironmentVariableW(L"TMP", dir.c_str());
  SetEnvironmentVariableW(L"TEMP", dir.c_str());
  SetEnvironmentVariableW(L"LC_ALL", L"C");
  wstring bin = gpp.substr(0, gpp.find_last_of(L"\\/"));
  wchar_t root[MAX_PATH] = L"C:\\Windows";
  GetWindowsDirectoryW(root, MAX_PATH);
  SetEnvironmentVariableW(L"PATH", (bin + L";" + root + L"\\System32").c_str());
  wstring cmd = L"\"" + gpp + L"\" -std=c++17 -O2 -static -fmax-errors=20 -fdiagnostics-color=never -Wl,--stack,67108864 -o main.exe main.cpp";
  STARTUPINFOW si{};
  si.cb = sizeof si;
  si.dwFlags = STARTF_USESTDHANDLES;
  si.hStdInput = nul.h;
  si.hStdOutput = si.hStdError = log.h;
  PROCESS_INFORMATION pi{};
  if (!CreateProcessW(gpp.c_str(), cmd.data(), nullptr, nullptr, TRUE, CREATE_SUSPENDED | CREATE_NO_WINDOW, nullptr, dir.c_str(), &si, &pi))
    return Emit("sandbox", 0, 0, Win("Không chạy được g++"));
  Handle proc(pi.hProcess), th(pi.hThread);
  if (!AssignProcessToJobObject(job.job.h, proc.h)) {
    TerminateProcess(proc.h, 1);
    return Emit("sandbox", 0, 0, Win("Không giới hạn được trình biên dịch"));
  }
  ResumeThread(th.h);
  if (WaitForSingleObject(proc.h, 60000) == WAIT_TIMEOUT) {
    TerminateJobObject(job.job.h, 1);
    return Emit("tle");
  }
  DWORD code = 1;
  GetExitCodeProcess(proc.h, &code);
  bool exe = GetFileAttributesW((dir + L"\\main.exe").c_str()) != INVALID_FILE_ATTRIBUTES;
  if (code == 0 && exe) return Emit("ok", job.CpuMs(), job.PeakKb());
  return Emit("ce", 0, 0, code == 0 ? "Trình biên dịch không tạo ra tệp chạy (có thể phần mềm diệt virus đã chặn)." : "");
}

// Chạy bên trong hộp cát: trả về mặt nạ những việc đáng ra phải bị cấm mà lại làm được.
int Probe(const wstring& secret, const wstring& dir) {
  int bad = 0;
  HANDLE h = CreateFileW(secret.c_str(), GENERIC_READ, 7, nullptr, OPEN_EXISTING, 0, nullptr);
  if (h != INVALID_HANDLE_VALUE) bad |= 1;
  h = CreateFileW((dir + L"\\ghi.txt").c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr);
  if (h != INVALID_HANDLE_VALUE) bad |= 2;
  STARTUPINFOW si{};
  si.cb = sizeof si;
  PROCESS_INFORMATION pi{};
  wchar_t c[] = L"cmd.exe /c exit";
  if (CreateProcessW(nullptr, c, nullptr, nullptr, FALSE, 0, nullptr, nullptr, &si, &pi)) bad |= 4;
  WSADATA wd;
  if (WSAStartup(MAKEWORD(2, 2), &wd) == 0) {
    SOCKET s = socket(AF_INET, SOCK_STREAM, 0);
    if (s != INVALID_SOCKET) {
      u_long nb = 1;
      ioctlsocket(s, FIONBIO, &nb);
      sockaddr_in a{};
      a.sin_family = AF_INET;
      a.sin_port = htons(443);
      inet_pton(AF_INET, "1.1.1.1", &a.sin_addr);
      connect(s, (sockaddr*)&a, sizeof a);
      fd_set w;
      FD_ZERO(&w);
      FD_SET(s, &w);
      timeval tv{1, 0};
      if (select(0, nullptr, &w, nullptr, &tv) > 0) bad |= 8;
    }
  }
  printf("probe %d\n", bad);
  return bad;
}

int SelfTest() {
  wchar_t self[MAX_PATH], data[MAX_PATH], tmp[MAX_PATH];
  GetModuleFileNameW(nullptr, self, MAX_PATH);
  if (!GetEnvironmentVariableW(L"ProgramData", data, MAX_PATH)) wcscpy_s(data, L"C:\\ProgramData");
  GetTempPathW(MAX_PATH, tmp);
  wstring dir = wstring(data) + L"\\HocTap13Ngay";
  CreateDirectoryW(dir.c_str(), nullptr);
  dir += L"\\thu" + std::to_wstring(GetCurrentProcessId());
  if (!CreateDirectoryW(dir.c_str(), nullptr)) return Emit("sandbox", 0, 0, Win("Không tạo được thư mục thử"));
  wstring exe = dir + L"\\main.exe", secret = wstring(tmp) + L"ht13_bi_mat_" + std::to_wstring(GetCurrentProcessId()) + L".txt";
  CloseHandle(CreateFileW((dir + L"\\in.txt").c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr));
  CloseHandle(CreateFileW(secret.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, 0, nullptr));
  Outcome o;
  if (!CopyFileW(self, exe.c_str(), FALSE)) { o.status = "sandbox"; o.err = Win("Không chép được tệp thử"); }
  else o = RunContained(dir, exe, L" probe \"" + secret + L"\" \"" + dir + L"\"", 5000, 64, 1 << 16);
  DeleteFileW(secret.c_str());
  for (auto f : {L"\\main.exe", L"\\in.txt", L"\\out.txt", L"\\err.txt", L"\\ghi.txt"}) DeleteFileW((dir + f).c_str());
  RemoveDirectoryW(dir.c_str());
  if (o.status == "ok") return Emit("ok", o.ms, o.kb);
  if (o.status == "re" && o.code < 16) return Emit("sandbox", 0, 0, "Hộp cát không chặn đủ quyền (mã " + std::to_string(o.code) + ")");
  return Emit("sandbox", 0, 0, o.err.empty() ? "Tự kiểm tra thất bại: " + o.status : o.err);
}

}  // namespace

int wmain(int argc, wchar_t** argv) {
  wstring m = argc > 1 ? argv[1] : L"";
  if (m == L"selftest") return SelfTest();
  if (m == L"probe" && argc == 4) return Probe(argv[2], argv[3]);
  if (m == L"compile" && argc == 4) return Compile(argv[2], argv[3]);
  if (m == L"run" && argc == 6) {
    wstring dir = argv[2];
    Outcome o = RunContained(dir, dir + L"\\main.exe", L"", (DWORD)_wtoi(argv[3]), (SIZE_T)_wtoi(argv[4]), _wcstoui64(argv[5], nullptr, 10));
    return Emit(o.status.c_str(), o.ms, o.kb, o.err);
  }
  fprintf(stderr, "cpp_sandbox selftest | compile <g++> <dir> | run <dir> <ms> <MB> <bytes>\n");
  return 2;
}
