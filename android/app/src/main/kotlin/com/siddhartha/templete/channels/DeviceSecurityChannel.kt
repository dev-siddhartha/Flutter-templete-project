package com.siddhartha.templete.channels

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.InetSocketAddress
import java.net.Socket
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * Checks for tools that change the running app, called by PluginDeviceSecurityChecks in Dart.
 *
 * A check that can't run throws. Dart then counts it as failed, never as clean.
 */
object DeviceSecurityChannel {
    private const val CHANNEL_NAME = "app/device_security"

    // Frida's default port and two common alternatives.
    private val FRIDA_PORTS = intArrayOf(27042, 27043, 27044)
    private const val PORT_TIMEOUT_MS = 150

    private val background = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL_NAME).setMethodCallHandler { call, result ->
            val check: (() -> Any)? = when (call.method) {
                "checkFridaPort" -> ::isFridaPortOpen
                "checkProcMaps" -> ::isLibraryInjected
                "checkTracerPid" -> ::isDebuggerAttached
                "getSignatureHash" -> ({ signatureHash(context) })
                else -> null
            }
            if (check == null) {
                result.notImplemented()
                return@setMethodCallHandler
            }
            background.execute {
                val outcome = runCatching(check)
                main.post {
                    outcome.fold(
                        { result.success(it) },
                        { result.error("CHECK_FAILED", it.javaClass.simpleName, null) },
                    )
                }
            }
        }
    }

    private fun isFridaPortOpen(): Boolean = FRIDA_PORTS.any { port ->
        try {
            Socket().use { it.connect(InetSocketAddress("127.0.0.1", port), PORT_TIMEOUT_MS) }
            true
        } catch (_: IOException) {
            false // Refused or timed out: nothing is listening.
        }
    }

    private fun isLibraryInjected(): Boolean =
        File("/proc/self/maps").useLines { ProcFiles.hasInjectedLibrary(it) }

    private fun isDebuggerAttached(): Boolean =
        ProcFiles.tracerPid(File("/proc/self/status").readText()) != 0

    /** SHA-256 of the certificate that signed this app, as lowercase hex. */
    private fun signatureHash(context: Context): String {
        val packages = context.packageManager
        val signature = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            packages.getPackageInfo(context.packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                .signingInfo?.apkContentsSigners?.firstOrNull()
        } else {
            @Suppress("DEPRECATION")
            packages.getPackageInfo(context.packageName, PackageManager.GET_SIGNATURES)
                .signatures?.firstOrNull()
        }
        val certificate = checkNotNull(signature) { "No signing certificate" }.toByteArray()
        return MessageDigest.getInstance("SHA-256").digest(certificate)
            .joinToString("") { "%02x".format(it) }
    }
}
