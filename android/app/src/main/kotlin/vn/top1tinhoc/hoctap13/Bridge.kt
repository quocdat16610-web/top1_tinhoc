package vn.top1tinhoc.hoctap13

import android.Manifest
import android.app.Activity
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/** Cầu nối Dart ↔ Android. Engine sống theo tiến trình, không theo màn hình. */
object Bridge {
    const val REQ_CAMERA = 41
    private const val REQ_OTHER = 42
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    const val REQ_SCREEN = 43
    private var pendingCamera: ((Boolean) -> Unit)? = null
    private var pendingScreen: ((Int, Intent?) -> Unit)? = null
    private val main = Handler(Looper.getMainLooper())
    var activity: Activity? = null

    fun engine(c: Context): FlutterEngine = engine ?: FlutterEngine(c.applicationContext).also { e ->
        engine = e
        val app = c.applicationContext
        channel = MethodChannel(e.dartExecutor.binaryMessenger, "hoctap13/native").also { ch ->
            ch.setMethodCallHandler { call, r ->
                try {
                    handle(app, call, r)
                } catch (x: Exception) {
                    r.error("native", x.message ?: x.javaClass.simpleName, null)
                }
            }
        }
        e.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint.createDefault())
    }

    fun emit(name: String, args: Map<String, Any?> = emptyMap()) {
        main.post { channel?.invokeMethod(name, args) }
    }

    private fun handle(c: Context, call: MethodCall, r: MethodChannel.Result) {
        when (call.method) {
            "apps" -> r.success(apps(c))
            "permissions" -> r.success(permissions(c))
            "requestPermission" -> {
                request(c, call.argument<String>("which") ?: "")
                r.success(null)
            }
            "focus" -> {
                val d = JSONArray()
                for (x in call.argument<List<Map<String, Any?>>>("deadlines") ?: emptyList()) {
                    d.put(JSONObject().put("id", x["id"]).put("title", x["title"]).put("at", (x["at"] as Number).toLong()).put("until", (x["until"] as Number).toLong()))
                }
                val s = JSONObject().put("on", call.argument<Boolean>("on") == true)
                    .put("apps", JSONArray(call.argument<List<String>>("apps") ?: emptyList<String>()))
                    .put("deadlines", d)
                FocusService.update(c, s, call.argument<Boolean>("suspended") == true)
                r.success(null)
            }
            "front" -> r.success(Front.nameIn(c, (call.argument<List<String>>("apps") ?: emptyList()).toSet()))
            "nudge" -> {
                Front.nudge(c, call.argument<String>("text") ?: "")
                r.success(null)
            }
            "cameraStart" -> {
                withCamera(c, r) { FaceCamera.start(c) }
            }
            "recordStart" -> {
                val kind = call.argument<String>("kind") ?: ""
                val speed = call.argument<Int>("speed") ?: 1
                fun askScreen() {
                    val a = activity ?: return r.success("Hãy mở ứng dụng rồi thử lại.")
                    pendingScreen?.invoke(Activity.RESULT_CANCELED, null)
                    // Android luôn tự hỏi người dùng trước khi cho quay màn hình.
                    pendingScreen = { code, data ->
                        if (code == Activity.RESULT_OK && data != null) {
                            RecordService.start(c, kind, speed, code, data)
                            r.success(null)
                        } else {
                            r.success("Bạn chưa cho phép quay màn hình.")
                        }
                    }
                    @Suppress("DEPRECATION")
                    a.startActivityForResult(c.getSystemService(MediaProjectionManager::class.java).createScreenCaptureIntent(), REQ_SCREEN)
                }
                when (kind) {
                    "screen" -> askScreen()
                    "both" -> needCamera(c, { r.success(it) }) { askScreen() }
                    else -> withCamera(c, r) { RecordService.start(c, kind, speed); null }
                }
            }
            "recordStop" -> {
                RecordService.stop()
                r.success(null)
            }
            "openVideo" -> {
                val u = Uri.parse(call.argument<String>("path") ?: "")
                val a = activity
                r.success(
                    if (u.scheme != "content" || a == null) "Hãy mở video bằng ứng dụng Tệp: ${u.path}" else try {
                        a.startActivity(Intent(Intent.ACTION_VIEW).setDataAndType(u, "video/mp4").addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION))
                        null
                    } catch (_: Exception) { "Không mở được video. Hãy xem trong Thư viện ảnh, thư mục HocTap13Ngay." },
                )
            }
            "cameraStop" -> {
                FaceCamera.stop(null)
                r.success(null)
            }
            else -> r.notImplemented()
        }
    }

    /** Chạy [go] khi có quyền camera; trả về null hoặc lời báo lỗi cho Dart. */
    private fun withCamera(c: Context, r: MethodChannel.Result, go: () -> String?) {
        needCamera(c, { r.success(it) }) { r.success(go()) }
    }

    private fun needCamera(c: Context, no: (String) -> Unit, yes: () -> Unit) {
        if (c.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) return yes()
        val a = activity ?: return no("Hãy mở ứng dụng để cấp quyền camera.")
        pendingCamera?.invoke(false)
        pendingCamera = { ok -> if (ok) yes() else no("Bạn chưa cấp quyền camera.") }
        a.requestPermissions(arrayOf(Manifest.permission.CAMERA), REQ_CAMERA)
    }

    fun cameraPermission(ok: Boolean) {
        val f = pendingCamera ?: return
        pendingCamera = null
        f(ok)
    }

    fun screenResult(code: Int, data: Intent?) {
        val f = pendingScreen ?: return
        pendingScreen = null
        f(code, data)
    }

    private val callApps = listOf(
        "com.zing.zalo", "com.facebook.orca", "com.whatsapp", "org.telegram.messenger", "com.viber.voip", "com.skype.raider",
        "jp.naver.line.android", "com.discord", "com.microsoft.teams", "com.google.android.apps.tachyon", "com.google.android.apps.meetings", "us.zoom.videomeetings",
    )

    private fun apps(c: Context): List<Map<String, Any>> {
        val pm = c.packageManager
        val safe = Guard.protectedPackages(c)
        return pm.queryIntentActivities(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER), 0)
            .map { it.activityInfo }.distinctBy { it.packageName }.filter { it.packageName !in safe }
            .map {
                val p = it.packageName
                mapOf("id" to p, "name" to it.applicationInfo.loadLabel(pm).toString(), "calls" to (p in callApps || pm.checkPermission("android.permission.MANAGE_OWN_CALLS", p) == PackageManager.PERMISSION_GRANTED))
            }
    }

    fun hasUsage(c: Context): Boolean {
        val m = c.getSystemService(AppOpsManager::class.java)
        @Suppress("DEPRECATION")
        val x = if (Build.VERSION.SDK_INT >= 29) m.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), c.packageName)
        else m.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), c.packageName)
        return x == AppOpsManager.MODE_ALLOWED
    }

    private fun granted(c: Context, p: String) = c.checkSelfPermission(p) == PackageManager.PERMISSION_GRANTED

    private fun permissions(c: Context): Map<String, Boolean> = mapOf(
        "usage" to hasUsage(c),
        "overlay" to Settings.canDrawOverlays(c),
        "notify" to (Build.VERSION.SDK_INT < 33 || granted(c, Manifest.permission.POST_NOTIFICATIONS)),
        "phone" to granted(c, Manifest.permission.READ_PHONE_STATE),
        "calls" to (Settings.Secure.getString(c.contentResolver, "enabled_notification_listeners") ?: "").contains(ComponentName(c, CallListener::class.java).flattenToString()),
        "battery" to c.getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(c.packageName),
    )

    private fun request(c: Context, which: String) {
        val a = activity ?: throw IllegalStateException("Hãy mở ứng dụng rồi thử lại.")
        val pkg = Uri.parse("package:${c.packageName}")
        fun runtime(p: String) {
            // Đã từ chối hẳn thì hệ thống không hỏi nữa: mở trang thông tin ứng dụng.
            val asked = c.getSharedPreferences("focus", 0)
            if (asked.getBoolean("asked_$p", false) && !a.shouldShowRequestPermissionRationale(p)) {
                a.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, pkg))
            } else {
                asked.edit().putBoolean("asked_$p", true).apply()
                a.requestPermissions(arrayOf(p), REQ_OTHER)
            }
        }
        when (which) {
            "usage" -> try {
                a.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS, pkg))
            } catch (_: Exception) {
                a.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            }
            "overlay" -> a.startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, pkg))
            "notify" -> if (Build.VERSION.SDK_INT >= 33) runtime(Manifest.permission.POST_NOTIFICATIONS)
            "phone" -> runtime(Manifest.permission.READ_PHONE_STATE)
            "calls" -> a.startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            "battery" -> a.startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
        }
    }
}
