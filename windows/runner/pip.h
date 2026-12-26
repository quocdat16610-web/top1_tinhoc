#pragma once
#include <algorithm>
#include <cstddef>
#include <cstdint>
#include <vector>

// Vẽ hình camera (BGRA) thành ô nhỏ có viền trắng ở góc dưới bên phải khung màn hình (BGRA).
inline void DrawPip(std::vector<uint8_t>& dst, int w, int h, const std::vector<uint8_t>& src, int sw, int sh) {
  if (sw <= 0 || sh <= 0 || src.size() < (size_t)sw * sh * 4 || dst.size() < (size_t)w * h * 4) return;
  const int edge = 3, gap = std::max(8, w / 60);
  int pw = w / 4, ph = (int)((int64_t)pw * sh / sw);
  if (ph > h / 2) {
    ph = h / 2;
    pw = (int)((int64_t)ph * sw / sh);
  }
  const int x0 = w - gap - pw, y0 = h - gap - ph;
  if (pw < 8 || ph < 8 || x0 < edge || y0 < edge) return;
  for (int y = -edge; y < ph + edge; y++) {
    uint8_t* o = dst.data() + ((size_t)(y0 + y) * w + (x0 - edge)) * 4;
    for (int x = -edge; x < pw + edge; x++, o += 4) {
      if (x < 0 || y < 0 || x >= pw || y >= ph) {
        o[0] = o[1] = o[2] = o[3] = 255;
        continue;
      }
      // Trung bình các điểm nguồn rơi vào ô này để hình thu nhỏ không bị rỗ.
      const int xa = (int)((int64_t)x * sw / pw), xb = std::max(xa + 1, (int)((int64_t)(x + 1) * sw / pw));
      const int ya = (int)((int64_t)y * sh / ph), yb = std::max(ya + 1, (int)((int64_t)(y + 1) * sh / ph));
      uint32_t c[3] = {0, 0, 0}, n = 0;
      for (int j = ya; j < yb; j++)
        for (int i = xa; i < xb; i++, n++) {
          const uint8_t* p = src.data() + ((size_t)j * sw + i) * 4;
          c[0] += p[0];
          c[1] += p[1];
          c[2] += p[2];
        }
      for (int k = 0; k < 3; k++) o[k] = (uint8_t)(c[k] / n);
      o[3] = 255;
    }
  }
}
