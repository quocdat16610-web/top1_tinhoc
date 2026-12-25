"""Tạo dữ liệu thử: một việc đã trễ 20 phút và một ứng dụng bị khóa. python3 seed.py <android|windows> <mã ứng dụng> [choi]"""
import datetime as d, json, sys
os_, app = sys.argv[1:3]
play = sys.argv[3:] == ['choi']  # đang trong giờ học, không bật khóa
now = d.datetime.now().replace(second=0, microsecond=0)
ms = lambda t: int(t.timestamp() * 1000)
h = d.timedelta(hours=1)
print(json.dumps({'v': 1, 't': {
    'settings': {'main': {'u': 1, 'start': now.strftime('%Y-%m-%d'), 'days': 13, 'wake': (now - 6 * h).strftime('%H:%M'), 'sleep': (now + 6 * h).strftime('%H:%M'),
                          'free': 240, 'freeBy': {}, 'focus': not play, 'grace': 10, 'maxLock': 3}},
    'focus': {os_: {'u': 1, 'apps': [app]}},
    'block': {'b1': {'u': 1, 'kind': 'problem', 'ref': '2', 'title': 'Bai thu', 'part': '', 'diff': 1, 's': ms(now - h), 'e': ms(now + h if play else now - h / 3)}},
}}))
