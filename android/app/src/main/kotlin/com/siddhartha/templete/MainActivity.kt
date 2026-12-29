package com.siddhartha.templete

import com.siddhartha.templete.channels.DeviceSecurityChannel
import com.siddhartha.templete.channels.ScreenSecurityChannel
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        DeviceSecurityChannel.register(applicationContext, messenger)
        ScreenSecurityChannel.register(this, messenger)
    }
}
