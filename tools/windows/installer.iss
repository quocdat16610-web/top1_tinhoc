; Bộ cài cho người dùng hiện tại, không cần quyền quản trị.
#define Src "..\..\build\windows\x64\runner\Release"
[Setup]
AppId={{8C1C5B0E-7B0B-4C55-9A53-13A7D0C0F013}
AppName=Học Tập 13 Ngày
AppVersion=1.0.0
AppPublisher=top1_tinhoc
DefaultDirName={localappdata}\Programs\HocTap13Ngay
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\..\build\installer
OutputBaseFilename=HocTap13Ngay-CaiDat
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\hoctap13.exe
[Files]
Source: "{#Src}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion
[Icons]
Name: "{autoprograms}\Học Tập 13 Ngày"; Filename: "{app}\hoctap13.exe"
Name: "{autodesktop}\Học Tập 13 Ngày"; Filename: "{app}\hoctap13.exe"; Tasks: desk
[Tasks]
Name: desk; Description: "Tạo biểu tượng trên màn hình nền"
[Run]
Filename: "{app}\hoctap13.exe"; Description: "Mở Học Tập 13 Ngày"; Flags: nowait postinstall skipifsilent
