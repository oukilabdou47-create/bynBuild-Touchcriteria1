package com.example.mouse_macro

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import rikka.shizuku.Shizuku

class MainActivity : FlutterActivity() {
    private val channelName = "mouse_macro/input"
    private var useRoot = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                fun arg(name: String, def: Int) = call.argument<Int>(name) ?: def
                when (call.method) {
                    "detect" -> result.success(detectEnvironment())
                    "tap" -> exec("input tap ${arg("x", 0)} ${arg("y", 0)}", result)
                    "swipe" -> exec(
                        "input swipe ${arg("x1", 0)} ${arg("y1", 0)} ${arg("x2", 0)} ${arg("y2", 0)} ${arg("duration", 300)}",
                        result
                    )
                    "keyEvent" -> exec("input keyevent ${arg("keyCode", 4)}", result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun detectEnvironment(): String {
        useRoot = checkRoot()
        if (useRoot) return "root"
        if (!Shizuku.pingBinder()) return "none"
        if (Shizuku.checkSelfPermission() == 0) return "shizuku"
        Shizuku.requestPermission(1001)
        return "shizuku_pending"
    }

    private fun checkRoot(): Boolean {
        return try {
            val p = Runtime.getRuntime().exec(arrayOf("su", "-c", "id"))
            val out = p.inputStream.bufferedReader().readText()
            p.waitFor()
            out.contains("uid=0")
        } catch (e: Exception) {
            false
        }
    }

    private fun shizukuProcess(cmd: String): Process {
        val method = Shizuku::class.java.getDeclaredMethod(
            "newProcess",
            Array<String>::class.java,
            Array<String>::class.java,
            String::class.java
        )
        method.isAccessible = true
        return method.invoke(null, arrayOf("sh", "-c", cmd), null, null) as Process
    }

    private fun exec(cmd: String, result: MethodChannel.Result) {
        try {
            val process = if (useRoot) {
                Runtime.getRuntime().exec(arrayOf("su", "-c", cmd))
            } else {
                shizukuProcess(cmd)
            }
            val code = process.waitFor()
            if (code == 0) result.success(null)
            else result.error("EXEC", process.errorStream.bufferedReader().readText(), null)
        } catch (e: Exception) {
            result.error("EXEC", e.toString(), null)
        }
    }
}
