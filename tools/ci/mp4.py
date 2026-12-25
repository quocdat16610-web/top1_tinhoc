"""Kiểm tra video vừa quay. python3 mp4.py <tệp> <giây ít nhất> <giây nhiều nhất> <số hình ít nhất> <số hình nhiều nhất>"""
import struct, sys

def boxes(b, i, end):
    while i + 8 <= end:
        n, t = struct.unpack('>I4s', b[i:i + 8]); h = 8
        if n == 1: n, h = struct.unpack('>Q', b[i + 8:i + 16])[0], 16
        if n < h: n = end - i
        yield t, i + h, min(i + n, end)
        i += n

def find(b, path, i=0, end=None):
    end = len(b) if end is None else end
    for t, s, e in boxes(b, i, end):
        if t == path[0]: return (s, e) if len(path) == 1 else find(b, path[1:], s, e)
    sys.exit(f'thiếu hộp {path[0]}: tệp hỏng')

b = open(sys.argv[1], 'rb').read()
lo, hi, flo, fhi = map(float, sys.argv[2:6])
m = find(b, [b'moov', b'trak', b'mdia'])
s, _ = find(b, [b'mdhd'], *m)
v = b[s]
scale, dur = struct.unpack('>IQ', b[s + 20:s + 32]) if v else struct.unpack('>II', b[s + 12:s + 20])
st = find(b, [b'minf', b'stbl'], *m)
s, _ = find(b, [b'stsz'], *st)
frames = struct.unpack('>I', b[s + 8:s + 12])[0]
s, _ = find(b, [b'moov', b'trak', b'tkhd'])
w, h = (x >> 16 for x in struct.unpack('>II', b[s + (88 if b[s] else 76):][:8]))
sec = dur / scale
ok = lo <= sec <= hi and flo <= frames <= fhi and w > 0 and h > 0
print(f'{w}x{h}, {sec:.2f} giây, {frames} hình, {len(b) // 1024} KB' + ('' if ok else f'; cần {lo}-{hi} giây, {flo}-{fhi} hình'))
sys.exit(not ok)
