package com.example.roeya

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.graphics.BitmapFactory
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.pdf.PdfDocument
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.io.OutputStream
import java.util.concurrent.Executors

internal class RoeyaMediaChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private companion object {
        const val OPEN = 30101
        const val SAVE = 30102
        const val UPLOAD_LIMIT = 10 * 1024 * 1024
        const val EXPORT_LIMIT = 16 * 1024 * 1024
    }

    private data class Export(val bytes: ByteArray, val mime: String, val name: String)
    private data class Pending(val result: MethodChannel.Result, val export: Export? = null, val pdf: Boolean = false)

    private val channel = MethodChannel(messenger, "roeya/media")
    private val io = Executors.newSingleThreadExecutor()
    private var pending: Pending? = null
    private var closed = false

    init { channel.setMethodCallHandler(::handle) }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (pending != null) {
            result.error("media_busy", null, null)
            return
        }
        try {
            when (call.method) {
                "pickImage" -> launch(Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    type = "image/*"
                    addCategory(Intent.CATEGORY_OPENABLE)
                }, OPEN, Pending(result))
                "save" -> {
                    val item = export(call)
                    val pdf = call.argument<Boolean>("pdf") == true
                    launch(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                        type = if (pdf) "application/pdf" else item.mime
                        addCategory(Intent.CATEGORY_OPENABLE)
                        putExtra(Intent.EXTRA_TITLE, item.name)
                    }, SAVE, Pending(result, item, pdf))
                }
                "share" -> share(export(call), result)
                else -> result.notImplemented()
            }
        } catch (_: Exception) {
            result.error("media_unavailable", null, null)
        }
    }

    private fun export(call: MethodCall): Export {
        val bytes = call.argument<ByteArray>("bytes") ?: throw IOException()
        val mime = call.argument<String>("mime") ?: throw IOException()
        require(bytes.isNotEmpty() && bytes.size <= EXPORT_LIMIT)
        require(mime in setOf("image/jpeg", "image/png", "image/webp", "image/gif"))
        val name = call.argument<String>("name") ?: throw IOException()
        require(name.matches(Regex("ROEYA-design\\.(jpg|png|webp|gif|pdf)")))
        return Export(bytes, mime, name)
    }

    @Suppress("DEPRECATION")
    private fun launch(intent: Intent, code: Int, request: Pending) {
        activity.startActivityForResult(intent, code)
        pending = request
    }

    fun acceptResult(code: Int, status: Int, uri: Uri?): Boolean {
        if (code != OPEN && code != SAVE) return false
        val request = pending ?: return true
        pending = null
        if (status != Activity.RESULT_OK || uri == null) {
            request.result.success(if (code == SAVE) false else null)
            return true
        }
        io.execute {
            try {
                val value = if (code == OPEN) readImage(uri) else {
                    val item = request.export ?: throw IOException()
                    val output = activity.contentResolver.openOutputStream(uri) ?: throw IOException()
                    output.use { if (request.pdf) writePdf(item.bytes, it) else it.write(item.bytes) }
                    true
                }
                finish(request.result) { success(value) }
            } catch (_: Exception) {
                finish(request.result) { error("media_failed", null, null) }
            }
        }
        return true
    }

    private fun readImage(uri: Uri): ByteArray {
        val input = activity.contentResolver.openInputStream(uri) ?: throw IOException()
        return input.use {
            val output = ByteArrayOutputStream()
            val buffer = ByteArray(32 * 1024)
            while (true) {
                val size = it.read(buffer)
                if (size < 0) break
                if (output.size() + size > UPLOAD_LIMIT) throw IOException("Image exceeds size limit")
                output.write(buffer, 0, size)
            }
            output.toByteArray()
        }
    }

    private fun share(item: Export, result: MethodChannel.Result) {
        io.execute {
            try {
                val directory = File(activity.cacheDir, "shared-designs").apply { mkdirs() }
                val cutoff = System.currentTimeMillis() - 86_400_000L
                directory.listFiles()?.filter { it.isFile && it.lastModified() < cutoff }?.forEach { it.delete() }
                val file = File.createTempFile("ROEYA-design-", ".${item.name.substringAfterLast('.')}", directory)
                file.writeBytes(item.bytes)
                val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.designs", file)
                finish(result) {
                    try {
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = item.mime
                            putExtra(Intent.EXTRA_STREAM, uri)
                            clipData = ClipData.newRawUri(item.name, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        activity.startActivity(Intent.createChooser(intent, null))
                        success(null)
                    } catch (_: Exception) {
                        error("media_failed", null, null)
                    }
                }
            } catch (_: Exception) {
                finish(result) { error("media_failed", null, null) }
            }
        }
    }

    private fun writePdf(bytes: ByteArray, output: OutputStream) {
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, size)
        if (size.outWidth <= 0 || size.outHeight <= 0) throw IOException()
        var sample = 1
        while (size.outWidth / sample > 2400 || size.outHeight / sample > 2400) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options) ?: throw IOException()
        try {
            val pdf = PdfDocument()
            try {
                val page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, 1).create())
                val scale = minOf(547f / bitmap.width, 794f / bitmap.height)
                val width = bitmap.width * scale
                val height = bitmap.height * scale
                val left = (595 - width) / 2
                val top = (842 - height) / 2
                page.canvas.drawBitmap(bitmap, null, RectF(left, top, left + width, top + height),
                    Paint(Paint.FILTER_BITMAP_FLAG))
                pdf.finishPage(page)
                pdf.writeTo(output)
            } finally {
                pdf.close()
            }
        } finally {
            bitmap.recycle()
        }
    }

    private fun finish(result: MethodChannel.Result, action: MethodChannel.Result.() -> Unit) {
        activity.runOnUiThread { if (!closed) result.action() }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        pending = null
        io.shutdown()
    }
}
