package com.siddhartha.templete.channels

/** Reads what the kernel reports about this process. Kept free of Android for unit tests. */
object ProcFiles {
    // Compared with lowercased lines, so every entry must be lowercase.
    internal val INJECTED_LIBRARIES = listOf(
        "/frida",
        "frida-agent",
        "frida-gadget",
        "/gadget.so",
        "linjector",
        "hluda",
        "re.frida.server",
        "xposedbridge",
        "edxposed",
        "lsposed",
    )

    fun hasInjectedLibrary(maps: Sequence<String>): Boolean = maps.any { line ->
        val lower = line.lowercase()
        INJECTED_LIBRARIES.any { it in lower }
    }

    /** The process ID of an attached debugger, or 0. */
    fun tracerPid(status: String): Int =
        checkNotNull(Regex("""TracerPid:\s*(\d+)""").find(status)) { "No TracerPid" }
            .groupValues[1].toInt()
}
