package com.aryankhade.trackit

import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        // Decoding a full-resolution receipt must not block the UI thread.
        val channel = MethodChannel(
            messenger, "trackit/receipt", StandardMethodCodec.INSTANCE,
            messenger.makeBackgroundTaskQueue()
        )
        channel.setMethodCallHandler { call, result ->
            if (call.method != "read") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val file = File(call.arguments as String)
                val image = InputImage.fromFilePath(applicationContext, Uri.fromFile(file))
                val reader = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
                try {
                    reader.process(image).addOnCompleteListener { task ->
                        reader.close()
                        if (!task.isSuccessful) {
                            result.error("recognition", "Cannot read receipt", null)
                            return@addOnCompleteListener
                        }
                        val lines = task.result.textBlocks.flatMap { it.lines }
                            .sortedBy { it.boundingBox?.top }
                        result.success(lines.map { it.text })
                    }
                } catch (error: Exception) {
                    reader.close()
                    throw error
                }
            } catch (error: Exception) {
                result.error("image", "Cannot open receipt: " + error.javaClass.simpleName, null)
            }
        }
    }
}
