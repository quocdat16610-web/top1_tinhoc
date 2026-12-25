package vn.top1tinhoc.hoctap13

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.os.PowerManager

/** Ứng dụng nào đang ở trước màn hình. Chỉ gọi trên luồng chính. */
object Front {
    private const val CH = "nhac"
    private var top = ""
    private var from = 0L

    fun foreground(c: Context, now: Long): String {
        val u = c.getSystemService(UsageStatsManager::class.java)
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

    /** Tên ứng dụng đang mở, chỉ khi nằm trong [apps], màn hình đang sáng và không có cuộc gọi. */
    fun nameIn(c: Context, apps: Set<String>): String? {
        if (!Bridge.hasUsage(c) || !c.getSystemService(PowerManager::class.java).isInteractive) return null
        val p = foreground(c, System.currentTimeMillis())
        if (p !in apps || p in Guard.protectedPackages(c) || Calls.incoming || Calls.busy(c)) return null
        return try { c.packageManager.getApplicationLabel(c.packageManager.getApplicationInfo(p, 0)).toString() } catch (_: Exception) { p }
    }

    fun nudge(c: Context, s: String) {
        val m = c.getSystemService(NotificationManager::class.java)
        m.createNotificationChannel(NotificationChannel(CH, "Nhắc khi chơi trong giờ học", NotificationManager.IMPORTANCE_HIGH))
        m.notify(
            2,
            Notification.Builder(c, CH).setSmallIcon(R.mipmap.ic_launcher).setContentTitle("Nhắc nhẹ").setContentText(s)
                .setStyle(Notification.BigTextStyle().bigText(s)).setAutoCancel(true).setTimeoutAfter(10 * 60 * 1000L)
                .setContentIntent(PendingIntent.getActivity(c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE))
                .build(),
        )
    }
}
