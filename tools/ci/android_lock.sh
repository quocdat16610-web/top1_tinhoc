#!/bin/bash
# Thử khóa ứng dụng thật trên máy ảo: phủ màn hình, cuộc gọi đến, trình gọi điện, mở khóa.
set -u
P=vn.top1tinhoc.hoctap13; T=com.android.chrome; mkdir -p anh; fail=0
adb root >/dev/null; adb wait-for-device
adb install -r build/app/outputs/flutter-apk/app-release.apk || exit 1
adb shell appops set $P GET_USAGE_STATS allow
adb shell appops set $P SYSTEM_ALERT_WINDOW allow
adb shell pm grant $P android.permission.READ_PHONE_STATE
adb shell pm grant $P android.permission.POST_NOTIFICATIONS
adb shell pm path $T || exit 1
adb shell settings put system screen_off_timeout 1800000
export TZ=$(adb shell getprop persist.sys.timezone | tr -d '\r')
python3 tools/ci/seed.py android $T > seed.json
# Chạy một lần để tạo thư mục dữ liệu rồi mới đặt dữ liệu thử.
adb shell am start -W -n $P/.MainActivity; sleep 12; adb exec-out screencap -p > anh/0_thietlap.png
D=/data/data/$P/files; O=$(adb shell stat -c %u:%g $D | tr -d '\r')
adb shell am force-stop $P; adb push seed.json $D/du_lieu.json >/dev/null; adb shell "rm -f $D/du_lieu.json.bak; chown $O $D/du_lieu.json; restorecon $D/du_lieu.json"
overlay() { adb shell dumpsys window windows | tr -d '\r' | awk '/Window #/{w=($0 ~ /'$P'/ && $0 !~ /MainActivity|Splash/)} w&&/ty=APPLICATION_OVERLAY/{print "1"; exit}' | grep -q 1; }
expect() { # mô tả, có|không
  local r=không; for i in 1 2 3 4 5 6 7 8 9 10; do if overlay; then r=có; else r=không; fi; [ $r = "$2" ] && break; sleep 1; done
  if [ $r = "$2" ]; then echo "ĐẠT   $1 (màn hình khóa: $r)"; else echo "HỎNG  $1: cần $2, thực tế $r"; fail=1; fi
  n=$((${n:-0}+1)); adb exec-out screencap -p > anh/$n.png
}
adb shell am start -W -n $P/.MainActivity; sleep 12
adb shell dumpsys activity services $P | grep -m1 -E "isForeground=true" && echo "ĐẠT   dịch vụ chạy công khai" || { echo "HỎNG  dịch vụ không chạy"; fail=1; }
expect "đang ở chính ứng dụng" không
open() { adb shell monkey -p $T -c android.intent.category.LAUNCHER 1 >/dev/null 2>&1; sleep 3; }
open; expect "mở ứng dụng bị khóa" có
adb emu gsm call 5551234; sleep 3; expect "có cuộc gọi đến" không
adb shell input keyevent KEYCODE_CALL; sleep 3; expect "đang nghe máy" không
adb emu gsm cancel 5551234; sleep 3; open; expect "hết cuộc gọi, việc chưa xong" có
adb shell am start -a android.intent.action.DIAL; sleep 3; expect "mở trình gọi điện" không
adb shell am start -a android.settings.SETTINGS; sleep 3; expect "mở Cài đặt" không
adb shell input keyevent KEYCODE_HOME; sleep 2; expect "màn hình chính" không
open; expect "mở lại ứng dụng bị khóa" có
adb shell am crash $P >/dev/null 2>&1; sleep 2
adb shell am force-stop $P; sleep 2; expect "buộc dừng thì gỡ khóa" không
# Nhắc khi chơi trong giờ học: khóa tắt, việc đang diễn ra, mở ứng dụng đã chọn quá 1 phút.
python3 tools/ci/seed.py android $T choi > seed.json
adb push seed.json $D/du_lieu.json >/dev/null; adb shell "rm -f $D/du_lieu.json.bak; chown $O $D/du_lieu.json; restorecon $D/du_lieu.json"
nhac() { adb shell dumpsys notification --noredact | tr -d '\r' | grep -q "Quay lại học"; }
adb shell am start -W -n $P/.MainActivity; sleep 12
nhac && { echo "HỎNG  nhắc khi chưa chơi"; fail=1; } || echo "ĐẠT   chưa chơi thì chưa nhắc"
open; expect "giờ học, khóa tắt: không phủ màn hình" không
for i in $(seq 24); do nhac && break; sleep 5; done
adb exec-out screencap -p > anh/nhac.png
nhac && echo "ĐẠT   chơi quá 1 phút trong giờ học thì nhắc" || { echo "HỎNG  không thấy thông báo nhắc"; fail=1; }
# Quay video: màn hình bình thường, màn hình x100, camera x10. Đọc lại tệp MP4 để kiểm tra.
adb shell appops set $P PROJECT_MEDIA allow; adb shell pm grant $P android.permission.CAMERA
V=/sdcard/Movies/HocTap13Ngay; cham() { python3 tools/ci/cham.py "$@"; }
quay() { # mô tả, loại, tốc độ, đuôi tệp, giây quay, giới hạn cho mp4.py
  local d=$1 kind=$2 sp=$3 tail=$4 s=$5; shift 5
  cham "$kind" && cham "$sp" && cham "Bắt đầu quay"
  sleep 1; adb exec-out screencap -p > anh/quay_$tail.png
  adb shell dumpsys window | grep -q "mCurrentFocus.*MediaProjectionPermission" && cham "Start now" "Start" "Start recording"
  sleep "$s"; adb exec-out screencap -p > anh/quay_${tail}_dang.png
  adb shell am startservice -n $P/.RecordService -a dung >/dev/null; sleep 5
  local f=$(adb shell "ls -t $V/*_$tail.mp4 2>/dev/null | head -1" | tr -d '\r')
  [ -n "$f" ] && adb pull "$f" anh/$tail.mp4 >/dev/null
  if r=$(python3 tools/ci/mp4.py anh/$tail.mp4 "$@" 2>&1); then echo "ĐẠT   $d: $r"; else echo "HỎNG  $d: $(echo "$r" | tail -1)"; fail=1; fi
}
adb shell am start -W -n $P/.MainActivity; sleep 5; cham "Quay video học"
quay "quay màn hình" "Màn hình" "Bình thường" manhinh_x1 12 9 25 10 900
quay "quay màn hình x100" "Màn hình" "Tua nhanh x100" manhinh_x100 40 0.2 0.8 8 24
quay "quay camera x10" "Camera sau" "Tua nhanh x10" camera_x10 20 1 4 30 120
quay "quay màn hình kèm camera" "Màn hình + camera" "Bình thường" manhinh-camera_x1 12 9 25 60 500
quay "quay màn hình kèm camera x10" "Màn hình + camera" "Tua nhanh x10" manhinh-camera_x10 20 1 4 30 120
adb exec-out screencap -p > anh/quay_xong.png
adb logcat -d | grep -E "FATAL EXCEPTION|AndroidRuntime: Process: $P" -A12 | grep -v "shell-initiated crash" | head -60 > anh/loi.txt; cat anh/loi.txt
exit $fail
