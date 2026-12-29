package com.siddhartha.templete.channels

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class ProcFilesTest {
    private fun injected(path: String) =
        ProcFiles.hasInjectedLibrary(sequenceOf("7f00-7f10 r-xp 00000000 fe:00 12  $path"))

    @Test
    fun `finds injected libraries in any letter case`() {
        for (path in listOf(
            "/data/local/tmp/frida-agent-64.so",
            "/data/app/x/lib/arm64/libFrida-Gadget.so",
            "/system/framework/XposedBridge.jar",
            "/data/adb/modules/EdXposed/lib.so",
            "/data/adb/modules/zygisk_LSPosed/lspd.so",
        )) assertTrue(path, injected(path))
    }

    @Test
    fun `every name can match a lowercased line`() {
        for (name in ProcFiles.INJECTED_LIBRARIES) assertEquals(name.lowercase(), name)
    }

    @Test
    fun `ordinary libraries are clean`() {
        assertFalse(injected("/system/lib64/libc.so"))
        assertFalse(injected("/data/app/com.example/lib/arm64/libflutter.so"))
    }

    @Test
    fun `reads the debugger's process ID and refuses a file without one`() {
        assertEquals(0, ProcFiles.tracerPid("Name:\tapp\nTracerPid:\t0\nUid:\t1"))
        assertEquals(4321, ProcFiles.tracerPid("TracerPid:\t4321"))
        assertThrows(IllegalStateException::class.java) { ProcFiles.tracerPid("Name:\tapp") }
    }
}
