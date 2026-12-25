"""Bấm vào nút có chữ cho trước trên máy ảo Android. python3 cham.py <chữ> [chữ khác…] (bấm cái đầu tiên tìm thấy)"""
import re, subprocess, sys, time
import xml.etree.ElementTree as E

def adb(*a): return subprocess.run(['adb', *a], capture_output=True, text=True).stdout

seen = []
for _ in range(8):
    adb('shell', 'uiautomator dump /sdcard/ui.xml')
    x = adb('exec-out', 'cat /sdcard/ui.xml')
    try:
        nodes = list(E.fromstring(x).iter('node'))
    except E.ParseError:
        nodes = []
    seen = [n.get('content-desc') or n.get('text') for n in nodes]
    for want in sys.argv[1:]:
        for n, s in zip(nodes, seen):
            if s and s.split('\n')[0] == want:
                a, b, c, d = map(int, re.findall(r'\d+', n.get('bounds')))
                adb('shell', 'input', 'tap', str((a + c) // 2), str((b + d) // 2))
                time.sleep(2)
                sys.exit()
    time.sleep(2)
print('Không thấy', sys.argv[1:], 'trong', [s for s in seen if s][:40])
sys.exit(1)
