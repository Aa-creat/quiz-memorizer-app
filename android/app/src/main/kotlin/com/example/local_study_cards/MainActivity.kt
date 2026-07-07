package com.example.local_study_cards

import android.net.Uri
import android.provider.OpenableColumns
import androidx.activity.result.ActivityResultLauncher
import androidx.activity.result.contract.ActivityResultContracts
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterFragmentActivity() {
    private val PICK_FILE_CHANNEL = "com.example.local_study_cards/pick_file"
    private var pendingResult: MethodChannel.Result? = null

    private val pickFileLauncher = registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri: Uri? ->
        val result = pendingResult
        pendingResult = null
        
        if (uri != null) {
            val cachePath = copyToCache(uri)
            if (cachePath != null) {
                result?.success(cachePath)
            } else {
                result?.error("IO_ERROR", "无法读取或保存文件", null)
            }
        } else {
            result?.success(null)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PICK_FILE_CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "pickFile") {
                if (pendingResult != null) {
                    result.error("ALREADY_PICKING", "操作进行中", null)
                } else {
                    pendingResult = result
                    try {
                        pickFileLauncher.launch(arrayOf("*/*"))
                    } catch (e: Exception) {
                        pendingResult = null
                        result.error("LAUNCH_FAILED", e.message, null)
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun copyToCache(uri: Uri): String? {
        return try {
            val fileName = getFileName(uri) ?: "imported_${System.currentTimeMillis()}.db"
            val cacheFile = File(cacheDir, fileName)
            contentResolver.openInputStream(uri)?.use { inputStream ->
                FileOutputStream(cacheFile).use { outputStream ->
                    inputStream.copyTo(outputStream)
                }
            }
            cacheFile.absolutePath
        } catch (e: Exception) {
            e.printStackTrace()
            null
        }
    }

    private fun getFileName(uri: Uri): String? {
        var name: String? = null
        try {
            contentResolver.query(uri, null, null, null, null)?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (nameIndex != -1) {
                        name = cursor.getString(nameIndex)
                    }
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
        return name
    }
}
