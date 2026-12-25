# Thử khóa trên Windows thật: cửa sổ của ứng dụng bị khóa phải tự thu nhỏ, ứng dụng khác thì không.
$ErrorActionPreference = 'Stop'
$env:PYTHONUTF8 = '1'; [Console]::OutputEncoding = [Text.Encoding]::UTF8
Add-Type @'
using System; using System.Runtime.InteropServices; using System.Text;
public static class W {
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  public static void Click(int x, int y) { SetCursorPos(x, y); System.Threading.Thread.Sleep(150); mouse_event(2,0,0,0,UIntPtr.Zero); mouse_event(4,0,0,0,UIntPtr.Zero); }
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t);
  public struct PT { public int x, y; }
  [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h, ref PT p);
  public static void ClickIn(IntPtr h, int x, int y) { PT p; p.x = x; p.y = y; ClientToScreen(h, ref p); Click(p.x, p.y); }
  public static IntPtr Find(string exe) {
    IntPtr r = IntPtr.Zero;
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p);
      if (IsWindowVisible(h) && GetWindowTextLength(h) > 0) { try { if (System.Diagnostics.Process.GetProcessById((int)p).ProcessName.ToLower() == exe) { r = h; return false; } } catch {} }
      return true; }, IntPtr.Zero);
    return r; }
  public static void Front(IntPtr h) { ShowWindow(h, 9); keybd_event(0x12,0,0,UIntPtr.Zero); SetForegroundWindow(h); keybd_event(0x12,0,2,UIntPtr.Zero); }
}
'@
function Snap($n) {
  Add-Type -AssemblyName System.Windows.Forms, System.Drawing
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  [System.Drawing.Graphics]::FromImage($i).CopyFromScreen(0, 0, 0, 0, $i.Size); $i.Save("$PWD\anh\$n.png")
}
New-Item -ItemType Directory -Force anh | Out-Null
$exe = "$PWD\build\windows\x64\runner\Release\hoctap13.exe"
$dir = "$env:APPDATA\vn.top1tinhoc\Hoc Tap 13 Ngay"
$bad = 0
function Check($name, $ok) { if ($ok) { "ĐẠT   $name" } else { "HỎNG  $name"; $script:bad++ } }

$p = Start-Process $exe -PassThru; Start-Sleep 12; $p.Refresh(); Snap '0_thietlap'
Check 'ứng dụng mở được' (-not $p.HasExited)
$q = Start-Process $exe -PassThru; Start-Sleep 3; $q.Refresh(); Check 'mở lần hai không tạo bản thứ hai' $q.HasExited
Stop-Process $p; Start-Sleep 2
Check 'thư mục dữ liệu đúng chỗ' (Test-Path $dir)

$edge = 'msedge'
[IO.File]::WriteAllText("$dir\du_lieu.json", (python tools\ci\seed.py windows "$edge.exe" | Out-String))
Remove-Item "$dir\du_lieu.json.bak" -ErrorAction SilentlyContinue
Start-Process msedge.exe '--no-first-run --new-window about:blank'; Start-Process notepad.exe; Start-Sleep 8
$h = [W]::Find($edge); $n = [W]::Find('notepad')
Check 'tìm thấy cửa sổ thử' ($h -ne [IntPtr]::Zero -and $n -ne [IntPtr]::Zero)
$p = Start-Process $exe -PassThru; Start-Sleep 12
[W]::Front($n); Start-Sleep 4; Check 'ứng dụng không chọn vẫn dùng bình thường' (-not [W]::IsIconic($n))
[W]::Front($h); Start-Sleep 5; Snap '1_khoa'
Check 'ứng dụng bị khóa tự thu nhỏ' ([W]::IsIconic($h))
[W]::Front($h); Start-Sleep 5; Check 'mở lại vẫn bị thu nhỏ' ([W]::IsIconic($h))
Check 'không tắt ứng dụng bị khóa' ([bool](Get-Process $edge -ErrorAction SilentlyContinue))
Stop-Process $p; Start-Sleep 2; [W]::Front($h); Start-Sleep 4; Check 'đóng Học Tập thì hết khóa' (-not [W]::IsIconic($h))

# Nhắc khi chơi trong giờ học: khóa tắt, việc đang diễn ra, mở ứng dụng đã chọn quá 1 phút.
[IO.File]::WriteAllText("$dir\du_lieu.json", (python tools\ci\seed.py windows "$edge.exe" choi | Out-String))
Remove-Item "$dir\du_lieu.json.bak" -ErrorAction SilentlyContinue
$p = Start-Process $exe -PassThru; Start-Sleep 12
[W]::Front($n); Start-Sleep 10; Check 'chưa chơi thì không ghi' (-not ([IO.File]::ReadAllText("$dir\du_lieu.json") -match '"play"'))
[W]::Front($h)
for ($i = 0; $i -lt 48; $i++) { Start-Sleep 2; if ([IO.File]::ReadAllText("$dir\du_lieu.json") -match '"play"') { break } }
Start-Sleep 1; Snap '2_nhac'
Check 'chơi quá 1 phút trong giờ học thì ghi nhận và nhắc' ([IO.File]::ReadAllText("$dir\du_lieu.json") -match '"play"')
Check 'chỉ nhắc, không thu nhỏ' (-not [W]::IsIconic($h))

# Quay video: bấm nút thật qua UI Automation rồi đọc lại tệp MP4.
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$A = [System.Windows.Automation.AutomationElement]
function Look($name) {
  $c = New-Object System.Windows.Automation.PropertyCondition $A::NameProperty, $name
  $w = [W]::Find('hoctap13'); $v = [W]::FindWindowEx($w, [IntPtr]::Zero, 'FLUTTERVIEW', $null)
  foreach ($x in $v, $w) { if ($x -ne [IntPtr]::Zero) { $e = $A::FromHandle($x).FindFirst([System.Windows.Automation.TreeScope]::Descendants, $c); if ($e) { return $e } } }
}
# Vị trí nút trong cửa sổ, dùng khi UI Automation không đọc được giao diện Flutter.
$pos = @{ 'Quay video học' = 210, 61; 'Camera' = 135, 117; 'Màn hình' = 251, 117; 'Bình thường' = 129, 199; 'Tua nhanh x100' = 551, 199; 'Bắt đầu quay' = 157, 272 }
function Tap($name) {
  $w = [W]::Find('hoctap13'); [W]::Front($w)
  for ($i = 0; $i -lt 3; $i++) {
    $e = Look $name
    if ($e) { $r = $e.Current.BoundingRectangle; [W]::Click([int]($r.X + $r.Width / 2), [int]($r.Y + $r.Height / 2)); Start-Sleep 1; return }
    Start-Sleep 1
  }
  Write-Host "      bấm theo vị trí: $name"
  if ($pos[$name]) { [W]::ClickIn($w, $pos[$name][0], $pos[$name][1]) }
  else { for ($x = 200; $x -lt 760; $x += 40) { [W]::ClickIn($w, $x, 78) } }  # nút trên thanh đỏ, chỗ còn lại của thanh không bấm được
  Start-Sleep 1
}
$vid = Join-Path ([Environment]::GetFolderPath('MyVideos')) 'HocTap13Ngay'
function Quay($name, $speed, $tail, $sec, $lim) {
  Tap 'Màn hình'; Tap $speed; Tap 'Bắt đầu quay'; Start-Sleep $sec; Snap "quay_$tail"; Tap 'Dừng quay'; Start-Sleep 4
  $f = Get-ChildItem "$vid\*_$tail.mp4" -ErrorAction SilentlyContinue | Select-Object -Last 1
  if ($f) { Copy-Item $f.FullName "anh\$tail.mp4"; $r = python tools\ci\mp4.py "anh\$tail.mp4" @lim 2>&1 | Select-Object -Last 1; Check "${name}: $r" ($LASTEXITCODE -eq 0) }
  else { Snap "loi_$tail"; Check "${name}: không có tệp" $false }
}
Tap 'Quay video học'
Quay 'quay màn hình' 'Bình thường' 'manhinh_x1' 10 @(8, 40, 40, 620)
Quay 'quay màn hình x100' 'Tua nhanh x100' 'manhinh_x100' 30 @(0.2, 0.8, 7, 26)
Tap 'Camera'; Tap 'Bắt đầu quay'; Start-Sleep 2; Snap 'quay_camera'
Check 'máy không có camera thì báo lỗi, không tạo tệp' (-not $p.HasExited -and -not (Get-ChildItem "$vid\*_camera_*" -ErrorAction SilentlyContinue))
Stop-Process $p
exit $bad
