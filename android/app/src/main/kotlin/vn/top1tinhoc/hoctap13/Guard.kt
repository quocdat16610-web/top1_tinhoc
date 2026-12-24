package vn.top1tinhoc.hoctap13

import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Context
import android.content.Intent
import android.provider.AlarmClock
import android.provider.Settings
import android.provider.Telephony
import android.telecom.TelecomManager
import android.view.accessibility.AccessibilityManager
import android.view.inputmethod.InputMethodManager

/** Những gói không bao giờ bị khóa, kể cả khi có tên trong danh sách. */
object Guard {
    private val fixed = setOf(
        "android", "com.android.systemui", "com.android.settings", "com.android.phone", "com.android.server.telecom", "com.android.incallui",
        "com.samsung.android.incallui", "com.samsung.android.dialer", "com.google.android.dialer", "com.android.dialer", "com.android.contacts", "com.google.android.contacts",
        "com.samsung.android.app.contacts", "com.android.emergency", "com.google.android.apps.safetyhub", "com.sec.android.app.safetyassurance",
        "com.android.permissioncontroller", "com.google.android.permissioncontroller", "com.android.packageinstaller", "com.google.android.packageinstaller",
        "com.google.android.gms", "com.google.android.marvin.talkback", "com.samsung.android.accessibility.talkback", "com.android.stk",
    )

    fun protectedPackages(c: Context): Set<String> {
        val s = HashSet(fixed)
        s.add(c.packageName)
        val pm = c.packageManager
        fun add(i: Intent) = pm.queryIntentActivities(i, 0).forEach { s.add(it.activityInfo.packageName) }
        fun attempt(f: () -> Unit) = try { f() } catch (_: Exception) {}
        attempt { add(Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)) }
        attempt { pm.resolveActivity(Intent(Intent.ACTION_DIAL), 0)?.let { s.add(it.activityInfo.packageName) } }
        attempt { pm.resolveActivity(Intent(AlarmClock.ACTION_SHOW_ALARMS), 0)?.let { s.add(it.activityInfo.packageName) } }
        attempt { pm.resolveActivity(Intent(Settings.ACTION_SETTINGS), 0)?.let { s.add(it.activityInfo.packageName) } }
        attempt { c.getSystemService(TelecomManager::class.java)?.defaultDialerPackage?.let { s.add(it) } }
        attempt { Telephony.Sms.getDefaultSmsPackage(c)?.let { s.add(it) } }
        attempt { c.getSystemService(InputMethodManager::class.java).enabledInputMethodList.forEach { s.add(it.packageName) } }
        attempt {
            c.getSystemService(AccessibilityManager::class.java).getEnabledAccessibilityServiceList(AccessibilityServiceInfo.FEEDBACK_ALL_MASK)
                .forEach { s.add(it.resolveInfo.serviceInfo.packageName) }
        }
        return s
    }
}
