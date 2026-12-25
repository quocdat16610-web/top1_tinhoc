"""Chạy thử phần camera nhắc tập trung của Học Tập 13 Ngày trên máy tính.

Cài một lần:   py -m pip install "opencv-python<5"
Chạy:          py thu_camera.py              nhắc sau 10 giây không thấy mặt
               py thu_camera.py --nhac 120   đúng mức mặc định trong app
               py thu_camera.py --camera 1   dùng camera khác
Thoát: bấm Q hoặc Esc trong cửa sổ, hoặc Ctrl+C.

Giống app Windows: mỗi giây xét một khung hình; "thấy mặt" nếu có mặt trong ít nhất
1 trên 5 khung gần nhất; hết mặt đủ lâu thì nhắc một lần, thấy mặt lại mới tính lần vắng mới.
Tệp này không biết lịch học và không tính thao tác gõ, bấm như app.
Khác app: ở đây OpenCV nhận diện, còn app dùng bộ của Windows hoặc Android, nên độ
nhạy không giống hệt. Hình chỉ nằm trong bộ nhớ: không lưu, không gửi.
"""

import argparse
import os
import sys
import time

try:
    import cv2
except ImportError:
    sys.exit('Chưa có OpenCV. Chạy: py -m pip install "opencv-python<5"')

NHAC = "Nhắc nhẹ: bạn vẫn đang học chứ? (camera không chắc chắn, bỏ qua nếu bạn đang viết ra giấy)"


class NhacTapTrung:
    """Phần quyết định, viết lại từ camera_face.cpp và App._face."""

    def __init__(self, giay_nhac):
        self.giay_nhac = giay_nhac
        self.lich_su = []
        self.vang_tu = None
        self.da_nhac = False

    def xet(self, co_mat, t):
        """Trả về (thấy mặt?, độ tin cậy %, số giây vắng, có nhắc không)."""
        self.lich_su = (self.lich_su + [co_mat])[-5:]
        n = sum(self.lich_su)
        if n:
            self.vang_tu = None
            self.da_nhac = False
            return True, n * 20, 0, False
        if self.vang_tu is None:
            self.vang_tu = t
        vang = t - self.vang_tu
        nhac = not self.da_nhac and vang >= self.giay_nhac
        self.da_nhac = self.da_nhac or nhac
        return False, 0, vang, nhac


def tao_bo_nhan_dien():
    if not hasattr(cv2, "CascadeClassifier"):
        sys.exit('Bản OpenCV này không hợp. Chạy: py -m pip install "opencv-python<5"')
    # Đọc bằng Python vì OpenCV không mở được đường dẫn có dấu tiếng Việt trên Windows.
    with open(os.path.join(cv2.data.haarcascades, "haarcascade_frontalface_default.xml"), encoding="utf-8") as f:
        fs = cv2.FileStorage(f.read(), cv2.FILE_STORAGE_READ | cv2.FILE_STORAGE_MEMORY)
    bo = cv2.CascadeClassifier()
    if not bo.read(fs.getFirstTopLevelNode()):
        sys.exit("Không nạp được bộ nhận diện khuôn mặt của OpenCV.")
    return bo


def tim_mat(bo, khung):
    """Các khung chữ nhật chứa mặt nhìn thẳng, theo tọa độ của ảnh gốc."""
    ti_le = max(1.0, khung.shape[1] / 640)
    xam = cv2.cvtColor(khung, cv2.COLOR_BGR2GRAY)
    xam = cv2.resize(xam, None, fx=1 / ti_le, fy=1 / ti_le)
    mat = bo.detectMultiScale(cv2.equalizeHist(xam), 1.1, 6, minSize=(50, 50))
    return [tuple(int(v * ti_le) for v in m) for m in mat]


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    p = argparse.ArgumentParser(description="Chạy thử camera nhắc tập trung")
    p.add_argument("--nhac", type=float, default=10, help="số giây không thấy mặt thì nhắc (app mặc định 120)")
    p.add_argument("--camera", type=int, default=0, help="số thứ tự camera")
    p.add_argument("--video", help="dùng tệp video thay cho camera")
    a = p.parse_args()

    bo = tao_bo_nhan_dien()
    if a.video:
        cap = cv2.VideoCapture(a.video)
    else:
        cap = cv2.VideoCapture(a.camera, cv2.CAP_DSHOW if sys.platform == "win32" else cv2.CAP_ANY)
    if not cap.isOpened():
        sys.exit("Không mở được camera. Tắt app khác đang dùng camera, kiểm tra Cài đặt Windows → "
                 "Quyền riêng tư → Camera, hoặc thử --camera 1.")
    fps = cap.get(cv2.CAP_PROP_FPS) or 25

    luat = NhacTapTrung(a.nhac)
    mat, chu, mau = [], "Dang khoi dong...", (200, 200, 200)
    lan_xet, truoc, nhac_den, so_khung, hong = None, None, -1.0, 0, 0
    so_nhac = 0
    print(f"Đang chạy, nhắc sau {a.nhac:g} giây không thấy mặt. Bấm Q trong cửa sổ để thoát.")
    try:
        while True:
            ok, khung = cap.read()
            if not ok:
                hong += 1
                if a.video or hong > 50:
                    if not a.video:
                        print("Camera không gửi hình.")
                    break
                time.sleep(0.1)
                continue
            hong = 0
            t = so_khung / fps if a.video else time.monotonic()
            so_khung += 1
            if lan_xet is None or t - lan_xet >= 1:
                lan_xet = t
                mat = tim_mat(bo, khung)
                thay, tin, vang, nhac = luat.xet(bool(mat), t)
                gio = f"giây {t:.0f}" if a.video else time.strftime("%H:%M:%S")
                if thay != truoc:
                    print(f"[{gio}] " + ("Thấy khuôn mặt hướng về camera" if thay else "Không thấy khuôn mặt (có thể đang cúi viết, hoặc thiếu sáng)"))
                    truoc = thay
                if nhac:
                    so_nhac += 1
                    nhac_den = t + 4
                    print(f"[{gio}] \a>>> {NHAC}")
                # cv2.putText không vẽ được chữ có dấu.
                chu = f"Thay mat - tin cay {tin}%" if thay else f"Khong thay mat {vang:.0f}/{a.nhac:g} giay"
                mau = (90, 200, 90) if thay else (60, 170, 255)
            for x, y, w, h in mat:
                cv2.rectangle(khung, (x, y), (x + w, y + h), (90, 200, 90), 2)
            r = khung.shape[1]
            cv2.rectangle(khung, (0, 0), (r, 40), (30, 30, 30), -1)
            cv2.putText(khung, chu, (10, 28), cv2.FONT_HERSHEY_SIMPLEX, 0.8, mau, 2, cv2.LINE_AA)
            if t < nhac_den:
                d = khung.shape[0]
                cv2.rectangle(khung, (0, d - 50), (r, d), (0, 110, 200), -1)
                cv2.putText(khung, "Nhac nhe: ban van dang hoc chu?", (10, d - 17), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 255, 255), 2, cv2.LINE_AA)
            cv2.imshow("Thu camera", khung)
            phim = cv2.waitKey(1) & 0xFF
            if phim in (27, ord("q"), ord("Q")) or cv2.getWindowProperty("Thu camera", cv2.WND_PROP_VISIBLE) < 1:
                break
    except KeyboardInterrupt:
        pass
    finally:
        cap.release()
        cv2.destroyAllWindows()
    print(f"Đã tắt camera. Số lần nhắc: {so_nhac}.")


if __name__ == "__main__":
    main()
