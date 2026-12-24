package vn.top1tinhoc.hoctap13

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.ImageFormat
import android.graphics.Matrix
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CaptureRequest
import android.media.FaceDetector
import android.media.ImageReader
import android.os.Handler
import android.os.HandlerThread
import android.view.WindowManager

/**
 * Chỉ trả lời "có khuôn mặt nhìn về máy hay không" bằng bộ phát hiện sẵn có của Android.
 * Khung hình nằm trong bộ nhớ, xử lý mỗi giây một khung rồi bỏ; không lưu, không gửi.
 */
object FaceCamera {
    private var thread: HandlerThread? = null
    private var device: CameraDevice? = null
    private var reader: ImageReader? = null
    private var last = 0L

    @SuppressLint("MissingPermission")
    fun start(c: Context): String? {
        stop(null)
        val m = c.getSystemService(CameraManager::class.java)
        val id = m.cameraIdList.firstOrNull { m.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_FRONT }
            ?: return "Không có camera trước."
        val ch = m.getCameraCharacteristics(id)
        val size = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!.getOutputSizes(ImageFormat.YUV_420_888)
            .filter { it.width >= 320 && it.height >= 240 }.minByOrNull { it.width * it.height } ?: return "Camera không có kích thước phù hợp."
        val sensor = ch.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 270
        val t = HandlerThread("face").also { it.start() }
        val h = Handler(t.looper)
        thread = t
        val r = ImageReader.newInstance(size.width, size.height, ImageFormat.YUV_420_888, 2)
        reader = r
        @Suppress("DEPRECATION")
        val display = c.getSystemService(WindowManager::class.java).defaultDisplay
        r.setOnImageAvailableListener({ rd ->
            val img = try { rd.acquireLatestImage() } catch (_: Exception) { null } ?: return@setOnImageAvailableListener
            img.use {
                val now = System.currentTimeMillis()
                if (now - last < 1000) return@use
                last = now
                val y = it.planes[0]
                val step = maxOf(1, it.width / 320)
                val w = it.width / step
                val hh = it.height / step
                val px = IntArray(w * hh)
                for (j in 0 until hh) for (i in 0 until w) {
                    val v = y.buffer.get(j * step * y.rowStride + i * step * y.pixelStride).toInt() and 255
                    px[j * w + i] = Color.rgb(v, v, v)
                }
                val deg = (sensor + display.rotation * 90) % 360
                var b = Bitmap.createBitmap(px, w, hh, Bitmap.Config.ARGB_8888)
                b = Bitmap.createBitmap(b, 0, 0, w, hh, Matrix().apply { postRotate(deg.toFloat()) }, true)
                // FaceDetector cần RGB_565 và chiều rộng chẵn.
                b = Bitmap.createBitmap(b, 0, 0, b.width and 1.inv(), b.height).copy(Bitmap.Config.RGB_565, false)
                val f = arrayOfNulls<FaceDetector.Face>(1)
                val n = FaceDetector(b.width, b.height, 1).findFaces(b, f)
                b.recycle()
                Bridge.emit("face", mapOf("state" to if (n > 0) "face" else "none", "confidence" to (f[0]?.confidence()?.toDouble() ?: 0.0)))
            }
        }, h)
        return try {
            m.openCamera(id, object : CameraDevice.StateCallback() {
                @Suppress("DEPRECATION")
                override fun onOpened(d: CameraDevice) {
                    if (reader !== r) return d.close()
                    device = d
                    try {
                        d.createCaptureSession(listOf(r.surface), object : CameraCaptureSession.StateCallback() {
                            override fun onConfigured(s: CameraCaptureSession) {
                                try {
                                    s.setRepeatingRequest(d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply { addTarget(r.surface) }.build().also { _: CaptureRequest -> }, null, h)
                                } catch (_: Exception) {
                                    stop("camera ngắt đột ngột")
                                }
                            }
                            override fun onConfigureFailed(s: CameraCaptureSession) = stop("không cấu hình được camera")
                        }, h)
                    } catch (_: Exception) {
                        stop("camera ngắt đột ngột")
                    }
                }
                override fun onDisconnected(d: CameraDevice) = stop("ứng dụng khác đang dùng camera")
                override fun onError(d: CameraDevice, e: Int) = stop("lỗi camera $e")
            }, h)
            null
        } catch (e: Exception) {
            stop(null)
            "Không mở được camera (${e.javaClass.simpleName})."
        }
    }

    /** [why] khác null thì báo cho giao diện biết camera đã tắt. */
    @Synchronized
    fun stop(why: String?) {
        val on = thread != null
        device?.close()
        device = null
        reader?.close()
        reader = null
        thread?.quitSafely()
        thread = null
        if (on && why != null) Bridge.emit("cameraError", mapOf("message" to why))
    }
}
