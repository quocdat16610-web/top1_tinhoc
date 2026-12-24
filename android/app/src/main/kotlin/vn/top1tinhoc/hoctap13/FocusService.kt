package vn.top1tinhoc.hoctap13

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Canh giờ và phủ màn hình nhắc lên ứng dụng bị khóa. Luôn có thông báo đang chạy.
 * Tự làm việc theo đồng hồ từ lần cập nhật cuối nên không cần mạng.
 */
class FocusService : Service() {
    companion object {
        private const val CH = "focus"
        private const val EXIT_MS = 60 * 60 * 1000L
        private var me: FocusService? = null
        private var suspended = false

        fun update(c: Context, s: JSONObject, susp: Boolean) {
            suspended = susp // chỉ ở bộ nhớ: tiến trình chết thì không còn tạm mở mãi
            c.getSharedPreferences("focus", 0).edit().putString("state", s.toString()).apply()
            val on = s.optBoolean("on")
            val m = me
            if (m != null) {
                if (on) m.reload() else m.stopSelf()
            } else if (on) {
                start(c)
            }
        }

        fun start(c: Context) {
            c.startForegroundService(Intent(c, FocusService::class.java))
        }

        fun poke() {
            me?.let { it.h.removeCallbacks(it.loop); it.h.post(it.loop) }
        }
    }

    private class Mark(val title: String, val at: Long, val until: Long)

    private val h = Handler(Looper.getMainLooper())
    private val loop = object : Runnable {
        override fun run() {
            h.removeCallbacks(this)
            val next = try { tick() } catch (e: Exception) { fail("", "lỗi ${e.javaClass.simpleName}"); hide(); 5000L }
            h.postDelayed(this, next)
        }
    }
    private var apps = emptySet<String>()
    private var marks = emptyList<Mark>()
    private var safe = emptySet<String>()
    private var top = ""
    private var from = 0L
    private var overlay: LinearLayout? = null
    private var shownFor = ""
    private var failed = ""
    private var noted = ""

    override fun onBind(i: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        me = this
        getSystemService(NotificationManager::class.java).createNotificationChannel(NotificationChannel(CH, "Chế độ tập trung", NotificationManager.IMPORTANCE_LOW))
        val n = note("Đang canh hạn các việc học")
        if (Build.VERSION.SDK_INT >= 34) startForeground(1, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE) else startForeground(1, n)
        Bridge.engine(this)
        reload()
    }

    override fun onStartCommand(i: Intent?, f: Int, id: Int) = START_STICKY

    override fun onDestroy() {
        h.removeCallbacksAndMessages(null)
        hide()
        me = null
        super.onDestroy()
    }

    private fun prefs() = getSharedPreferences("focus", 0)

    fun reload() {
        val s = JSONObject(prefs().getString("state", "{}") ?: "{}")
        if (!s.optBoolean("on")) return stopSelf()
        val a = s.optJSONArray("apps")
        apps = (0 until (a?.length() ?: 0)).map { a!!.getString(it) }.toSet()
        val d = s.optJSONArray("deadlines")
        marks = (0 until (d?.length() ?: 0)).map { d!!.getJSONObject(it) }.map { Mark(it.optString("title"), it.getLong("at"), it.getLong("until")) }
        safe = Guard.protectedPackages(this)
        Calls.listen(this)
        h.removeCallbacks(loop)
        h.post(loop)
    }

    private fun current(): Mark? {
        val t = System.currentTimeMillis()
        if (t < prefs().getLong("exit", 0)) return null
        return marks.firstOrNull { it.at <= t && t < it.until }
    }

    /** Trả về số mili giây tới lần kiểm tra kế tiếp. */
    private fun tick(): Long {
        Calls.refresh(this)
        val now = System.currentTimeMillis()
        val m = current()
        note(m)
        if (m == null) {
            hide()
            if (Calls.watching) return 1000
            val next = marks.map { it.at }.filter { it > now }.minOrNull() ?: return 30000
            return (next - now).coerceIn(200, 30000)
        }
        if (suspended || Calls.incoming || Calls.busy(this)) {
            hide()
            return 500
        }
        if (!getSystemService(PowerManager::class.java).isInteractive) return 2000
        if (!Bridge.hasUsage(this)) {
            fail("", "chưa có quyền xem ứng dụng đang mở")
            hide()
            return 5000
        }
        val p = foreground(now)
        if (p !in apps || p in safe) {
            hide()
            return 500
        }
        val name = try { packageManager.getApplicationLabel(packageManager.getApplicationInfo(p, 0)).toString() } catch (_: Exception) { p }
        if (!Settings.canDrawOverlays(this)) {
            fail(p, "chưa có quyền hiển thị trên ứng dụng khác", name)
            return 2000
        }
        show(p, name, m)
        return 500
    }

    private fun fail(app: String, why: String, name: String = "ứng dụng") {
        if (failed == app + why) return
        failed = app + why
        Bridge.emit("blockFailed", mapOf("app" to app, "name" to name, "why" to why))
    }

    private fun foreground(now: Long): String {
        val u = getSystemService(UsageStatsManager::class.java)
        val ev = u.queryEvents(if (from == 0L) now - 6 * 3600 * 1000L else from, now)
        val e = UsageEvents.Event()
        while (ev.hasNextEvent()) {
            ev.getNextEvent(e)
            @Suppress("DEPRECATION")
            if (e.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND) top = e.packageName
        }
        from = now - 3000 // sự kiện có thể tới trễ
        return top
    }

    private fun show(p: String, name: String, m: Mark) {
        if (overlay != null && shownFor == p) return
        hide()
        val pad = (24 * resources.displayMetrics.density).toInt()
        val v = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setPadding(pad, pad, pad, pad)
            setBackgroundColor(Color.rgb(0, 54, 58))
        }
        fun text(s: String, size: Float) = v.addView(TextView(this).apply {
            text = s
            textSize = size
            gravity = Gravity.CENTER
            setTextColor(Color.WHITE)
            setPadding(0, 0, 0, pad)
        })
        text("$name đang tạm khóa", 24f)
        text("Quá hạn: ${m.title}\nTự mở khi làm xong, muộn nhất ${SimpleDateFormat("HH:mm", Locale.ROOT).format(Date(m.until))}.", 17f)
        fun button(s: String, f: () -> Unit) = Button(this).apply {
            text = s
            isAllCaps = false
            setOnClickListener { f() }
            v.addView(this)
        }
        button("Mở Học Tập 13 Ngày") { go(Intent(this, MainActivity::class.java)) }
        button("Về màn hình chính") { go(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)) }
        button("Gọi điện / khẩn cấp") { go(Intent(Intent.ACTION_DIAL)) }
        val exit = button("Giữ 5 giây để thoát khẩn cấp (60 phút)") {}
        val fire = Runnable {
            prefs().edit().putLong("exit", System.currentTimeMillis() + EXIT_MS).apply()
            Bridge.emit("exit")
            hide()
        }
        exit.setOnTouchListener { b, e ->
            when (e.action) {
                MotionEvent.ACTION_DOWN -> { exit.text = "Tiếp tục giữ…"; h.postDelayed(fire, 5000) }
                MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> { exit.text = "Giữ 5 giây để thoát khẩn cấp (60 phút)"; h.removeCallbacks(fire); b.performClick() }
            }
            true
        }
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT, WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            // Không giữ phím hệ thống: thanh trạng thái, nút Home và cuộc gọi vẫn dùng được.
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.OPAQUE,
        )
        try {
            getSystemService(WindowManager::class.java).addView(v, lp)
            overlay = v
            shownFor = p
            failed = ""
            Bridge.emit("blocked", mapOf("app" to p, "name" to name))
        } catch (e: Exception) {
            fail(p, "Android từ chối phủ màn hình (${e.javaClass.simpleName})", name)
        }
    }

    private fun go(i: Intent) {
        try {
            startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        } catch (_: Exception) {
        }
    }

    private fun hide() {
        overlay?.let { try { getSystemService(WindowManager::class.java).removeView(it) } catch (_: Exception) {} }
        overlay = null
        shownFor = ""
    }

    private fun note(m: Mark?) {
        val s = when {
            m == null -> "Đang canh hạn các việc học"
            suspended || Calls.incoming -> "Có cuộc gọi: đang tạm mở khóa"
            else -> "Đang khóa ${apps.size} ứng dụng: ${m.title}"
        }
        if (s == noted) return
        noted = s
        getSystemService(NotificationManager::class.java).notify(1, note(s))
    }

    private fun note(s: String): Notification = Notification.Builder(this, CH)
        .setSmallIcon(R.mipmap.ic_launcher).setContentTitle("Chế độ tập trung").setContentText(s).setOngoing(true)
        .setContentIntent(PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE))
        .build()
}

class BootReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        if (i.action != Intent.ACTION_BOOT_COMPLETED && i.action != Intent.ACTION_MY_PACKAGE_REPLACED) return
        val s = JSONObject(c.getSharedPreferences("focus", 0).getString("state", "{}") ?: "{}")
        if (s.optBoolean("on")) try { FocusService.start(c) } catch (_: Exception) {}
    }
}
