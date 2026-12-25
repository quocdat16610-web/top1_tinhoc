package vn.top1tinhoc.hoctap13

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    // Dùng chung một engine với dịch vụ khóa để đồng bộ vẫn chạy khi đóng màn hình.
    override fun provideFlutterEngine(context: Context): FlutterEngine = Bridge.engine(context)
    override fun shouldDestroyEngineWithHost() = false

    override fun onStart() {
        super.onStart()
        Bridge.activity = this
    }

    override fun onStop() {
        super.onStop()
        FaceCamera.stop("đã rời khỏi ứng dụng")
    }

    override fun onDestroy() {
        if (Bridge.activity === this) Bridge.activity = null
        super.onDestroy()
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(code: Int, result: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(code, result, data)
        if (code == Bridge.REQ_SCREEN) Bridge.screenResult(result, data)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code == Bridge.REQ_CAMERA) Bridge.cameraPermission(results.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }
}
