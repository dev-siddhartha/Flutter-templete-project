package com.siddhartha.templete.channels

import android.app.Activity
import android.view.WindowManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** FLAG_SECURE blocks screenshots, recording and the recents thumbnail; TalkBack still works. */
object ScreenSecurityChannel {
    private const val CHANNEL_NAME = "app/screen_security"

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            val protect = call.arguments as? Boolean
            if (call.method != "setProtected" || protect == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val secure = WindowManager.LayoutParams.FLAG_SECURE
            activity.window.setFlags(if (protect) secure else 0, secure)
            result.success(null)
        }
    }
}
