package com.cfproxy.cf_proxy

import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

class MainActivity : FlutterActivity() {
    private val channelName = "mistport/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUri" -> {
                        val uri = call.argument<String>("uri") ?: ""
                        val pkg = call.argument<String>("package")
                        result.success(openUri(uri, pkg))
                    }
                    "getFilesDir" -> {
                        result.success(filesDir.absolutePath)
                    }
                    "startTransferService" -> {
                        startTransferService()
                        result.success(true)
                    }
                    "stopTransferService" -> {
                        stopTransferService()
                        result.success(true)
                    }
                    "protectSecret" -> {
                        val plain = call.argument<String>("plaintext") ?: ""
                        result.success(protectSecret(plain))
                    }
                    "unprotectSecret" -> {
                        val cipher = call.argument<String>("ciphertext") ?: ""
                        result.success(unprotectSecret(cipher))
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

    /// 严格按浏览器唤起外部 App 的标准构造 Intent：
    /// ACTION_VIEW + CATEGORY_BROWSABLE + FLAG_ACTIVITY_NEW_TASK，
    /// 确保目标 App（尤其是使用透明 ExternalControlActivity 跳板的 Clash Meta）在独立任务栈拉到前台。
    private fun openUri(uri: String, targetPackage: String? = null): Boolean {
        if (uri.isEmpty()) return false
        val parsed = Uri.parse(uri)
        try {
            val intent = Intent(Intent.ACTION_VIEW, parsed).apply {
                addCategory(Intent.CATEGORY_BROWSABLE)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (!targetPackage.isNullOrBlank()) {
                    setPackage(targetPackage)
                }
            }
            startActivity(intent)
            return true
        } catch (_: ActivityNotFoundException) {
            // 部分 App 未声明 BROWSABLE 或安装了非默认包名版本，下面继续兜底
        } catch (_: Exception) {
        }

        return try {
            val fallback = Intent(Intent.ACTION_VIEW, parsed).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                if (!targetPackage.isNullOrBlank()) {
                    setPackage(targetPackage)
                }
            }
            startActivity(fallback)
            true
        } catch (_: ActivityNotFoundException) {
            false
        } catch (_: Exception) {
            false
        }
    }

    private fun startTransferService() {
        try {
            val intent = Intent(this, ConfigTransferService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (_: Exception) {
        }
    }

    private fun stopTransferService() {
        try {
            stopService(Intent(this, ConfigTransferService::class.java))
        } catch (_: Exception) {
        }
    }

    private fun getOrCreateAesKey(): SecretKey? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return null
        val alias = "mistport_secret_key_v1"
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        val existing = ks.getKey(alias, null) as? SecretKey
        if (existing != null) return existing

        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        val spec = KeyGenParameterSpec.Builder(
            alias,
            KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT
        )
            .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
            .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
            .setKeySize(256)
            .build()
        gen.init(spec)
        return gen.generateKey()
    }

    private fun protectSecret(plaintext: String): String? {
        if (plaintext.isEmpty()) return ""
        return try {
            val key = getOrCreateAesKey() ?: return null
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.ENCRYPT_MODE, key)
            val iv = cipher.iv
            val encrypted = cipher.doFinal(plaintext.toByteArray(Charsets.UTF_8))
            val combined = ByteArray(iv.size + encrypted.size)
            System.arraycopy(iv, 0, combined, 0, iv.size)
            System.arraycopy(encrypted, 0, combined, iv.size, encrypted.size)
            Base64.encodeToString(combined, Base64.NO_WRAP)
        } catch (_: Exception) {
            null
        }
    }

    private fun unprotectSecret(ciphertext: String): String? {
        if (ciphertext.isEmpty()) return ""
        return try {
            val key = getOrCreateAesKey() ?: return null
            val combined = Base64.decode(ciphertext, Base64.NO_WRAP)
            if (combined.size <= 12) return null
            val iv = combined.copyOfRange(0, 12)
            val body = combined.copyOfRange(12, combined.size)
            val cipher = Cipher.getInstance("AES/GCM/NoPadding")
            cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(128, iv))
            String(cipher.doFinal(body), Charsets.UTF_8)
        } catch (_: Exception) {
            null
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
