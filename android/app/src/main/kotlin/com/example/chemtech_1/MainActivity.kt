package com.example.chemtech_1

import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // لجعل الشاشة كاملة
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes.layoutInDisplayCutoutMode =
                WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
        }

        // لجعل المحتوى يظهر خلف شريط الحالة
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }

    // إضافة هذه الدالة للتأكد من أن FlutterFragmentActivity تعمل بشكل صحيح
    override fun configureFlutterEngine(flutterEngine: io.flutter.embedding.engine.FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // يمكنك تسجيل plugins هنا إذا لزم الأمر
        // GeneratedPluginRegistrant.registerWith(flutterEngine)
    }
}