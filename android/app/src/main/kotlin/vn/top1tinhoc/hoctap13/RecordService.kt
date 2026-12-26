package vn.top1tinhoc.hoctap13

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.ImageFormat
import android.graphics.Paint
import android.graphics.PixelFormat
import android.graphics.RectF
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.MediaRecorder
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.HandlerThread
import android.os.IBinder
import android.os.Looper
import android.os.ParcelFileDescriptor
import android.os.PowerManager
import android.os.StatFs
import android.os.SystemClock
import android.provider.MediaStore
import android.util.DisplayMetrics
import android.view.WindowManager
import java.io.File
import java.nio.ByteBuffer
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Quay camera hoặc màn hình thành MP4 trên điện thoại này, chỉ khi người dùng bấm quay.
 * Luôn có thông báo kèm nút dừng. Không thu tiếng, không gửi đi đâu.
 */
class RecordService : Service() {
    companion object {
        private const val CH = "quay"
        private const val STOP = "dung"
        private const val MB = 1024L * 1024
        private var me: RecordService? = null

        fun start(c: Context, kind: String, speed: Int, code: Int = 0, data: Intent? = null) {
            c.startForegroundService(Intent(c, RecordService::class.java).putExtra("kind", kind).putExtra("speed", speed).putExtra("code", code).putExtra("data", data))
        }

        fun stop() {
            me?.finish(null)
        }
    }

    private val h = Handler(Looper.getMainLooper())
    private var rec: MediaRecorder? = null
    private var uri: Uri? = null
    private var file: File? = null
    private var pfd: ParcelFileDescriptor? = null
    private var device: CameraDevice? = null
    private var preview: ImageReader? = null
    private var pip: ImageReader? = null
    private var face: Bitmap? = null
    private var thread: HandlerThread? = null
    private var projection: MediaProjection? = null
    private var display: VirtualDisplay? = null
    private var wake: PowerManager.WakeLock? = null
    private var started = false
    @Volatile private var ended = false
    private var shown = 0L

    override fun onBind(i: Intent?): IBinder? = null

    override fun onStartCommand(i: Intent?, f: Int, id: Int): Int {
        if (i?.action == STOP) {
            finish(null)
            return START_NOT_STICKY
        }
        if (me != null || i == null) return START_NOT_STICKY
        me = this
        val kind = i.getStringExtra("kind") ?: ""
        val speed = i.getIntExtra("speed", 1).coerceIn(1, 1000)
        val both = kind == "both"
        val screen = kind == "screen" || both
        try {
            getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(CH, "Đang quay video", NotificationManager.IMPORTANCE_LOW))
            val n = note("${if (both) "Đang quay màn hình và camera" else if (screen) "Đang quay màn hình" else "Đang quay camera"}${if (speed > 1) " (tua nhanh x$speed)" else ""}")
            if (Build.VERSION.SDK_INT >= 30) {
                startForeground(3, n, (if (screen) ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION else 0) or (if (!screen || both) ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA else 0))
            } else {
                startForeground(3, n)
            }
            wake = getSystemService(PowerManager::class.java).newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "hoctap13:quay").apply { acquire(12 * 3600 * 1000L) }
            if (screen) {
                @Suppress("DEPRECATION")
                startScreen(speed, i.getIntExtra("code", 0), i.getParcelableExtra("data")!!, both)
            } else {
                startCamera(kind == "cam_front", speed)
            }
        } catch (e: Exception) {
            finish("Không quay được: ${e.message ?: e.javaClass.simpleName}")
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        finish(null)
        super.onDestroy()
    }

    private fun note(s: String): Notification = Notification.Builder(this, CH)
        .setSmallIcon(R.mipmap.ic_launcher).setContentTitle(s).setContentText("Bấm Dừng để lưu video").setOngoing(true).setUsesChronometer(true)
        .setContentIntent(PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE))
        .addAction(Notification.Action.Builder(null, "Dừng", PendingIntent.getService(this, 1, Intent(this, RecordService::class.java).setAction(STOP), PendingIntent.FLAG_IMMUTABLE)).build())
        .build()

    /** Chuẩn bị tệp và bộ mã hóa; hình được đưa vào qua `rec.surface`. */
    private fun recorder(kind: String, w: Int, hh: Int, speed: Int, turn: Int): MediaRecorder {
        val free = StatFs(Environment.getExternalStorageDirectory().path).availableBytes
        check(free > 500 * MB) { "bộ nhớ còn dưới 500 MB" }
        val name = "HocTap_${SimpleDateFormat("yyyy-MM-dd_HH-mm-ss", Locale.ROOT).format(Date())}_${mapOf("screen" to "manhinh", "both" to "manhinh-camera")[kind] ?: "camera"}_x$speed.mp4"
        @Suppress("DEPRECATION")
        val r = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(this) else MediaRecorder()
        rec = r
        r.setVideoSource(MediaRecorder.VideoSource.SURFACE)
        r.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
        r.setVideoEncoder(MediaRecorder.VideoEncoder.H264)
        r.setVideoSize(w, hh)
        r.setVideoFrameRate(30)
        r.setVideoEncodingBitRate(if (kind != "camera") 6_000_000 else 5_000_000)
        // Tua nhanh: thời gian trong video co lại [speed] lần. Nhiều máy không tự bỏ bớt hình,
        // nên khi tua nhanh ta chỉ đưa vào đúng 30/speed hình mỗi giây (xem [every]).
        if (speed > 1) r.setCaptureRate(30.0 / speed)
        r.setOrientationHint(turn)
        r.setMaxFileSize(minOf(free - 300 * MB, 3800 * MB))
        if (Build.VERSION.SDK_INT >= 29) {
            val v = ContentValues().apply {
                put(MediaStore.Video.Media.DISPLAY_NAME, name)
                put(MediaStore.Video.Media.MIME_TYPE, "video/mp4")
                put(MediaStore.Video.Media.RELATIVE_PATH, "Movies/HocTap13Ngay")
                put(MediaStore.Video.Media.IS_PENDING, 1)
            }
            val u = contentResolver.insert(MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY), v) ?: error("không tạo được tệp video")
            uri = u
            pfd = contentResolver.openFileDescriptor(u, "rw")
            r.setOutputFile(pfd!!.fileDescriptor)
        } else {
            file = File(getExternalFilesDir(Environment.DIRECTORY_MOVIES), name)
            r.setOutputFile(file!!.path)
        }
        r.setOnInfoListener { _, what, _ ->
            if (what == MediaRecorder.MEDIA_RECORDER_INFO_MAX_FILESIZE_REACHED) finish("Video đã đủ lớn hoặc bộ nhớ sắp đầy nên đã tự dừng quay.")
        }
        r.setOnErrorListener { _, _, _ -> finish("Quay bị ngắt giữa chừng.") }
        r.prepare()
        return r
    }

    /** Gọi [f] ngay rồi lặp lại theo nhịp tua nhanh, trên luồng phụ, cho tới khi dừng. */
    private fun every(speed: Int, th: Handler, f: () -> Unit) {
        val gap = 1000L * speed / if (speed > 1) 30 else 15
        th.post(object : Runnable {
            override fun run() {
                if (ended) return
                val t = SystemClock.uptimeMillis()
                try { f() } catch (_: Exception) { h.post { finish("Quay bị ngắt giữa chừng.") }; return }
                th.postAtTime(this, t + gap)
            }
        })
    }

    private fun begun() {
        started = true
        Bridge.emit("record", mapOf("state" to "started"))
    }

    private fun startScreen(speed: Int, code: Int, data: Intent, both: Boolean) {
        val p = getSystemService(MediaProjectionManager::class.java).getMediaProjection(code, data) ?: error("Android chưa cho phép quay màn hình")
        projection = p
        p.registerCallback(object : MediaProjection.Callback() {
            override fun onStop() = finish("Android đã dừng quay màn hình.")
        }, h)
        val m = DisplayMetrics()
        @Suppress("DEPRECATION")
        getSystemService(WindowManager::class.java).defaultDisplay.getRealMetrics(m)
        val k = minOf(1.0, 1600.0 / maxOf(m.widthPixels, m.heightPixels))
        val w = (m.widthPixels * k).toInt() / 16 * 16
        val hh = (m.heightPixels * k).toInt() / 16 * 16
        val r = recorder(if (both) "both" else "screen", w, hh, speed, 0)
        val out = r.surface // mỗi lần đọc r.surface là một đối tượng mới nên phải giữ lại
        val rd = if (speed > 1 || both) ImageReader.newInstance(w, hh, PixelFormat.RGBA_8888, 3) else null
        preview = rd
        display = p.createVirtualDisplay("HocTap13Ngay", w, hh, (m.densityDpi * k).toInt().coerceAtLeast(120), DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR, rd?.surface ?: out, null, h)
        r.start()
        if (rd != null) {
            val t = HandlerThread("tuanhanh").also { it.start() }
            thread = t
            var bmp: Bitmap? = null
            if (both) startPip(Handler(t.looper))
            val edge = Paint().apply { color = Color.WHITE }
            val smooth = Paint(Paint.FILTER_BITMAP_FLAG)
            every(speed, Handler(t.looper)) {
                // Màn hình đứng yên thì không có hình mới: dùng lại hình trước.
                rd.acquireLatestImage()?.use { im ->
                    val pl = im.planes[0]
                    val bw = pl.rowStride / pl.pixelStride
                    val b = bmp?.takeIf { it.width == bw } ?: Bitmap.createBitmap(bw, hh, Bitmap.Config.ARGB_8888).also { bmp = it }
                    b.copyPixelsFromBuffer(pl.buffer)
                }
                val b = bmp
                if (b != null) {
                    val c = out.lockHardwareCanvas()
                    try {
                        c.drawBitmap(b, 0f, 0f, null)
                        face?.let { f ->
                            // Ô camera ở góc dưới bên phải, rộng khoảng một phần ba cạnh ngắn của video.
                            val k = minOf(w, hh) * 0.36f / minOf(f.width, f.height)
                            val gap = minOf(w, hh) * 0.04f
                            val box = RectF(w - gap - f.width * k, hh - 2 * gap - f.height * k, w - gap, hh - 2 * gap)
                            c.drawRect(box.left - 3, box.top - 3, box.right + 3, box.bottom + 3, edge)
                            c.drawBitmap(f, null, box, smooth)
                        }
                    } finally { out.unlockCanvasAndPost(c) }
                    b.prepareToDraw()
                }
            }
        }
        begun()
    }

    /** Mở camera trước để lấy hình cho ô nhỏ. Mọi việc chạy trên [th], cùng luồng với chỗ vẽ. */
    @SuppressLint("MissingPermission")
    private fun startPip(th: Handler) {
        val m = getSystemService(CameraManager::class.java)
        val id = m.cameraIdList.firstOrNull { m.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == CameraCharacteristics.LENS_FACING_FRONT } ?: error("máy không có camera trước")
        val ch = m.getCameraCharacteristics(id)
        val size = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!.getOutputSizes(ImageFormat.YUV_420_888).filter { it.width >= 320 }.minByOrNull { it.width * it.height } ?: error("camera không có kích thước phù hợp")
        val sensor = ch.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 270
        val rd = ImageReader.newInstance(size.width, size.height, ImageFormat.YUV_420_888, 2)
        pip = rd
        var last = 0L
        rd.setOnImageAvailableListener({ x ->
            val img = try { x.acquireLatestImage() } catch (_: Exception) { null } ?: return@setOnImageAvailableListener
            img.use {
                val now = SystemClock.uptimeMillis()
                if (ended || now - last < 60) return@use
                last = now
                @Suppress("DEPRECATION")
                val rot = getSystemService(WindowManager::class.java).defaultDisplay.rotation * 90
                val v = thumb(it, (sensor + rot) % 360)
                val fw = v["w"] as Int
                val fh = v["h"] as Int
                val b = face?.takeIf { f -> f.width == fw && f.height == fh } ?: Bitmap.createBitmap(fw, fh, Bitmap.Config.ARGB_8888)
                b.copyPixelsFromBuffer(ByteBuffer.wrap(v["rgba"] as ByteArray))
                face = b
                if (now - shown >= 1000) {
                    shown = now
                    Bridge.emit("record", v)
                }
            }
        }, th)
        m.openCamera(id, object : CameraDevice.StateCallback() {
            @Suppress("DEPRECATION")
            override fun onOpened(d: CameraDevice) {
                if (ended) return d.close()
                device = d
                try {
                    d.createCaptureSession(listOf(rd.surface), object : CameraCaptureSession.StateCallback() {
                        override fun onConfigured(s: CameraCaptureSession) {
                            if (ended) return
                            try {
                                s.setRepeatingRequest(d.createCaptureRequest(CameraDevice.TEMPLATE_PREVIEW).apply { addTarget(rd.surface) }.build(), null, h)
                            } catch (_: Exception) {
                                finish("Camera ngắt đột ngột.")
                            }
                        }
                        override fun onConfigureFailed(s: CameraCaptureSession) = finish("Không cấu hình được camera.")
                    }, h)
                } catch (_: Exception) {
                    finish("Camera ngắt đột ngột.")
                }
            }
            override fun onDisconnected(d: CameraDevice) = finish("Ứng dụng khác đang dùng camera.")
            override fun onError(d: CameraDevice, e: Int) = finish("Lỗi camera $e.")
        }, h)
    }

    @SuppressLint("MissingPermission")
    private fun startCamera(front: Boolean, speed: Int) {
        val m = getSystemService(CameraManager::class.java)
        val want = if (front) CameraCharacteristics.LENS_FACING_FRONT else CameraCharacteristics.LENS_FACING_BACK
        val id = m.cameraIdList.firstOrNull { m.getCameraCharacteristics(it).get(CameraCharacteristics.LENS_FACING) == want } ?: error(if (front) "máy không có camera trước" else "máy không có camera sau")
        val ch = m.getCameraCharacteristics(id)
        val map = ch.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)!!
        val sizes = map.getOutputSizes(MediaRecorder::class.java)
        val size = sizes.filter { it.width <= 1280 }.maxByOrNull { it.width * it.height } ?: sizes.minByOrNull { it.width * it.height } ?: error("camera không có kích thước phù hợp")
        val small = map.getOutputSizes(ImageFormat.YUV_420_888).filter { it.width >= 320 }.minByOrNull { it.width * it.height } ?: error("camera không có kích thước phù hợp")
        val sensor = ch.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
        @Suppress("DEPRECATION")
        val rot = getSystemService(WindowManager::class.java).defaultDisplay.rotation * 90
        val turn = if (front) (sensor + rot) % 360 else (sensor - rot + 360) % 360
        val r = recorder("camera", size.width, size.height, speed, turn)
        val out = r.surface // mỗi lần đọc r.surface là một đối tượng mới nên phải giữ lại
        val t = HandlerThread("xemtruoc").also { it.start() }
        thread = t
        val pv = ImageReader.newInstance(small.width, small.height, ImageFormat.YUV_420_888, 2)
        preview = pv
        pv.setOnImageAvailableListener({ rd ->
            val img = try { rd.acquireLatestImage() } catch (_: Exception) { null } ?: return@setOnImageAvailableListener
            img.use {
                val now = System.currentTimeMillis()
                if (now - shown < 1000) return@use
                shown = now
                Bridge.emit("record", thumb(it, turn))
            }
        }, Handler(t.looper))
        m.openCamera(id, object : CameraDevice.StateCallback() {
            @Suppress("DEPRECATION")
            override fun onOpened(d: CameraDevice) {
                if (ended) return d.close()
                device = d
                try {
                    d.createCaptureSession(listOf(out, pv.surface), object : CameraCaptureSession.StateCallback() {
                        override fun onConfigured(s: CameraCaptureSession) {
                            if (ended) return
                            try {
                                s.setRepeatingRequest(d.createCaptureRequest(CameraDevice.TEMPLATE_RECORD).apply { if (speed == 1) addTarget(out); addTarget(pv.surface) }.build(), null, h)
                                r.start()
                                if (speed > 1) {
                                    val one = d.createCaptureRequest(CameraDevice.TEMPLATE_RECORD).apply { addTarget(out); addTarget(pv.surface) }.build()
                                    every(speed, Handler(t.looper)) { s.capture(one, null, h) }
                                }
                                begun()
                            } catch (_: Exception) {
                                finish("Camera ngắt đột ngột.")
                            }
                        }
                        override fun onConfigureFailed(s: CameraCaptureSession) = finish("Không cấu hình được camera.")
                    }, h)
                } catch (_: Exception) {
                    finish("Camera ngắt đột ngột.")
                }
            }
            override fun onDisconnected(d: CameraDevice) = finish("Ứng dụng khác đang dùng camera.")
            override fun onError(d: CameraDevice, e: Int) = finish("Lỗi camera $e.")
        }, h)
    }

    /** Hình nhỏ đã xoay đúng chiều để căn góc máy; chỉ ở trong bộ nhớ. */
    private fun thumb(im: Image, turn: Int): Map<String, Any?> {
        val step = maxOf(1, im.width / 320)
        val w = im.width / step
        val hh = im.height / step
        val side = turn % 180 != 0
        val ow = if (side) hh else w
        val oh = if (side) w else hh
        val out = ByteArray(ow * oh * 4)
        val (yp, up, vp) = im.planes
        for (j in 0 until hh) for (i in 0 until w) {
            val sx = i * step
            val sy = j * step
            val y = (yp.buffer.get(sy * yp.rowStride + sx * yp.pixelStride).toInt() and 255).toFloat()
            val c = sy / 2 * up.rowStride + sx / 2 * up.pixelStride
            val u = (up.buffer.get(c).toInt() and 255) - 128
            val v = (vp.buffer.get(sy / 2 * vp.rowStride + sx / 2 * vp.pixelStride).toInt() and 255) - 128
            val x = when (turn) { 90 -> hh - 1 - j; 180 -> w - 1 - i; 270 -> j; else -> i }
            val z = when (turn) { 90 -> i; 180 -> hh - 1 - j; 270 -> w - 1 - i; else -> j }
            val o = (z * ow + x) * 4
            out[o] = (y + 1.402f * v).toInt().coerceIn(0, 255).toByte()
            out[o + 1] = (y - 0.344f * u - 0.714f * v).toInt().coerceIn(0, 255).toByte()
            out[o + 2] = (y + 1.772f * u).toInt().coerceIn(0, 255).toByte()
            out[o + 3] = -1
        }
        return mapOf("state" to "preview", "w" to ow, "h" to oh, "rgba" to out)
    }

    /** Dừng và lưu. [why] khác null: tự dừng vì lý do này. */
    private fun finish(why: String?) {
        if (ended) return
        ended = true
        var ok = started
        // Chờ hình cuối ghi xong rồi mới đóng bộ mã hóa.
        thread?.let { it.quitSafely(); if (Looper.myLooper() != it.looper) it.join(1000) }
        try { rec?.stop() } catch (_: Exception) { ok = false } // chưa có hình nào
        rec?.release()
        device?.close()
        display?.release()
        preview?.close()
        pip?.close()
        try { projection?.stop() } catch (_: Exception) {}
        try { pfd?.close() } catch (_: Exception) {}
        try {
            uri?.let {
                if (ok) contentResolver.update(it, ContentValues().apply { put(MediaStore.Video.Media.IS_PENDING, 0) }, null, null) else contentResolver.delete(it, null, null)
            }
            if (!ok) file?.delete()
        } catch (_: Exception) {
            ok = false
        }
        wake?.let { if (it.isHeld) it.release() }
        if (ok) {
            Bridge.emit("record", mapOf("state" to "done", "path" to (uri?.toString() ?: file?.path), "note" to why))
        } else {
            Bridge.emit("record", mapOf("state" to "error", "message" to (why ?: "Quay quá ngắn nên chưa có hình nào.")))
        }
        me = null
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }
}
