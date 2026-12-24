package vn.top1tinhoc.hoctap13

import android.Manifest
import android.app.Notification
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioManager
import android.os.Build
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.telephony.PhoneStateListener
import android.telephony.TelephonyCallback
import android.telephony.TelephonyManager

/**
 * Chỉ cuộc gọi ĐẾN mới tạm mở khóa. Cuộc gọi đi không mở khóa các ứng dụng khác,
 * nhưng khi đang có bất kỳ cuộc gọi nào thì không phủ màn hình (xem [busy]).
 */
object Calls {
    private var sim = false
    private val voip = HashSet<String>()
    private var voipLive = false
    private var last = false
    private var callback: Any? = null

    val incoming get() = sim || voipLive

    /** Đang đổ chuông hoặc đang gọi, kể cả gọi đi và gọi khẩn cấp. */
    fun busy(c: Context) = c.getSystemService(AudioManager::class.java).mode != AudioManager.MODE_NORMAL

    private fun publish() {
        if (incoming == last) return
        last = incoming
        Bridge.emit("call", mapOf("state" to if (last) "ringing" else "idle", "source" to if (sim) "sim" else "app"))
        FocusService.poke()
    }

    private fun onState(state: Int) {
        when (state) {
            TelephonyManager.CALL_STATE_RINGING -> sim = true
            TelephonyManager.CALL_STATE_IDLE -> sim = false
        }
        publish()
    }

    @Suppress("DEPRECATION")
    fun listen(c: Context) {
        if (callback != null || c.checkSelfPermission(Manifest.permission.READ_PHONE_STATE) != PackageManager.PERMISSION_GRANTED) return
        val tm = c.getSystemService(TelephonyManager::class.java) ?: return
        try {
            if (Build.VERSION.SDK_INT >= 31) {
                val cb = object : TelephonyCallback(), TelephonyCallback.CallStateListener {
                    override fun onCallStateChanged(state: Int) = onState(state)
                }
                tm.registerTelephonyCallback(c.mainExecutor, cb)
                callback = cb
            } else {
                val l = object : PhoneStateListener() {
                    @Deprecated("Android 11 trở xuống")
                    override fun onCallStateChanged(state: Int, number: String?) = onState(state)
                }
                tm.listen(l, PhoneStateListener.LISTEN_CALL_STATE)
                callback = l
            }
        } catch (_: Exception) {
        }
    }

    fun voipRinging(key: String) {
        voip.add(key)
        voipLive = true
        publish()
    }

    fun voipGone(key: String) {
        voip.remove(key)
    }

    /** Thông báo đổ chuông biến mất khi bắt máy: coi là còn gọi cho tới khi âm thanh về bình thường. */
    fun refresh(c: Context) {
        if (voipLive && voip.isEmpty() && !busy(c)) {
            voipLive = false
            publish()
        }
    }

    val watching get() = voipLive
}

/** Tùy chọn: chỉ xem loại thông báo có phải cuộc gọi đến hay không, không đọc nội dung. */
class CallListener : NotificationListenerService() {
    override fun onNotificationPosted(n: StatusBarNotification) {
        val x = n.notification
        if (x.category != Notification.CATEGORY_CALL || n.packageName == packageName) return
        val type = if (Build.VERSION.SDK_INT >= 31) x.extras.getInt(Notification.EXTRA_CALL_TYPE, 0) else 0
        // 1 = cuộc gọi đến; ứng dụng cũ không ghi loại thì dựa vào màn hình đổ chuông toàn màn hình.
        if (type == 1 || (type == 0 && x.fullScreenIntent != null)) Calls.voipRinging(n.key)
    }

    override fun onNotificationRemoved(n: StatusBarNotification) = Calls.voipGone(n.key)
}
