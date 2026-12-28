package com.group05.english_pronunciation_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import org.vosk.Model
import org.vosk.Recognizer
import java.io.File
import java.io.RandomAccessFile
import java.util.concurrent.Executors
import java.util.zip.ZipInputStream

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "speak_up/offline_speech")
            .setMethodCallHandler { call, result ->
                if (call.method != "transcribe") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.arguments as? String
                if (path == null) {
                    result.error("invalid_path", "Missing WAV file", null)
                    return@setMethodCallHandler
                }
                worker.execute {
                    try {
                        val text = transcribe(File(path))
                        result.success(text)
                    } catch (e: Exception) {
                        result.error("offline_speech", e.message, null)
                    }
                }
            }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }

    private fun modelDirectory(): File {
        val name = "vosk-model-small-en-us-0.15"
        val directory = File(noBackupFilesDir, name)
        val ready = File(directory, "ready")
        if (ready.isFile) return directory
        ZipInputStream(assets.open("$name.zip")).use { archive ->
            while (true) {
                val entry = archive.nextEntry ?: break
                if (entry.isDirectory) continue
                val file = File(noBackupFilesDir, entry.name)
                require(file.canonicalPath.startsWith(directory.canonicalPath + File.separator))
                file.parentFile?.mkdirs()
                file.outputStream().use { archive.copyTo(it) }
            }
        }
        ready.createNewFile()
        return directory
    }

    private fun transcribe(wav: File): String {
        val parts = mutableListOf<String>()
        Model(modelDirectory().absolutePath).use { model ->
            Recognizer(model, 16000f).use { recognizer ->
                RandomAccessFile(wav, "r").use { input ->
                    // WAV can contain metadata chunks before the PCM data.
                    require(input.readInt() == 0x52494646)
                    input.seek(8)
                    require(input.readInt() == 0x57415645)
                    while (input.filePointer + 8 <= input.length()) {
                        val chunk = input.readInt()
                        val size = Integer.reverseBytes(input.readInt())
                        require(size >= 0 && size <= input.length() - input.filePointer)
                        if (chunk != 0x64617461) {
                            input.seek(input.filePointer + size + size % 2)
                            continue
                        }
                        val buffer = ByteArray(8192)
                        var remaining = size
                        while (remaining > 0) {
                            val count = minOf(buffer.size, remaining)
                            input.readFully(buffer, 0, count)
                            if (recognizer.acceptWaveForm(buffer, count)) {
                                parts.add(JSONObject(recognizer.result).getString("text"))
                            }
                            remaining -= count
                        }
                        break
                    }
                }
                parts.add(JSONObject(recognizer.finalResult).getString("text"))
            }
        }
        return parts.filter { it.isNotBlank() }.joinToString(" ")
    }
}
