package com.cfproxy.cf_proxy

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "mistport/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUri" -> {
                        val uri = call.argument<String>("uri") ?: ""
                        result.success(openUri(uri))
                    }
                    "getFilesDir" -> {
                        result.success(filesDir.absolutePath)
                    }
                    "saveToDownloads" -> {
                        val fileName = call.argument<String>("fileName") ?: "mistport.yaml"
                        val content = call.argument<String>("content") ?: ""
                        val savedPath = saveToDownloads(fileName, content)
                        if (savedPath != null) {
                            result.success(savedPath)
                        } else {
                            result.error("SAVE_FAILED", "Unable to save file to Downloads", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /// 只唤起这个 URL Scheme 对应的那一个 App（链接由 Dart 端按选中的客户端拼好）。
    /// 没有能处理它的 App 时返回 false，不弹选择器、不乱开别的客户端。
    private fun openUri(uri: String): Boolean {
        if (uri.isEmpty()) return false
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri))
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        } catch (e: Exception) {
            false
        }
    }

    /// Android 10+ 免权限通过 MediaStore 写入系统「下载/MistPort」目录，彻底解决分区存储写失败问题。
    private fun saveToDownloads(fileName: String, content: String): String? {
        val safeName = fileName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
        val bytes = content.toByteArray(Charsets.UTF_8)
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val resolver = contentResolver
                val relPath = "${Environment.DIRECTORY_DOWNLOADS}/MistPort/"
                val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
                // 清理同名旧文件，避免系统反复生成 (1)、(2) 副本
                try {
                    resolver.delete(
                        collection,
                        "${MediaStore.MediaColumns.DISPLAY_NAME}=? AND ${MediaStore.MediaColumns.RELATIVE_PATH}=?",
                        arrayOf(safeName, relPath)
                    )
                } catch (_: Exception) {
                }

                val values = ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, safeName)
                    put(MediaStore.MediaColumns.MIME_TYPE, "application/octet-stream")
                    put(MediaStore.MediaColumns.RELATIVE_PATH, relPath)
                    put(MediaStore.MediaColumns.IS_PENDING, 1)
                }
                val itemUri = resolver.insert(collection, values) ?: return null
                resolver.openOutputStream(itemUri, "w")?.use { out ->
                    out.write(bytes)
                    out.flush()
                } ?: return null

                values.clear()
                values.put(MediaStore.MediaColumns.IS_PENDING, 0)
                resolver.update(itemUri, values, null, null)
                "Download/MistPort/$safeName"
            } else {
                val dir = File(
                    Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
                    "MistPort"
                )
                if (!dir.exists()) dir.mkdirs()
                val outFile = File(dir, safeName)
                outFile.writeBytes(bytes)
                outFile.absolutePath
            }
        } catch (_: Exception) {
            try {
                val fallback = File(filesDir, safeName)
                fallback.writeBytes(bytes)
                fallback.absolutePath
            } catch (_: Exception) {
                null
            }
        }
    }
}
