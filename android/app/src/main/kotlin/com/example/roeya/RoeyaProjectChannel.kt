package com.example.roeya

import android.app.Activity
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.KeyStore
import java.security.MessageDigest
import java.util.concurrent.Executors
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/** Encrypted, app-private project files. No network, public paths or storage permission. */
internal class RoeyaProjectChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val channel = MethodChannel(messenger, "roeya/projects")
    private val io = Executors.newSingleThreadExecutor()
    @Volatile private var closed = false
    private val root = File(activity.noBackupFilesDir, "projects-v1")

    init { channel.setMethodCallHandler(::handle) }

    private fun key(): SecretKey {
        val store = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (store.getKey("roeya-projects-v1", null) as? SecretKey)?.let { return it }
        return KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore").apply {
            init(KeyGenParameterSpec.Builder("roeya-projects-v1",
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT)
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).build())
        }.generateKey()
    }

    private fun owner(call: MethodCall): File {
        val uid = call.argument<String>("owner") ?: error("Missing owner")
        require(uid.isNotBlank() && uid.length <= 128)
        val hash = MessageDigest.getInstance("SHA-256").digest(uid.toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it.toInt() and 255) }
        return File(root, hash)
    }

    private fun project(call: MethodCall): File {
        val id = call.argument<String>("id") ?: error("Missing project")
        require(id.matches(Regex("[a-zA-Z0-9_-]{1,100}")))
        val folder = File(owner(call), id).canonicalFile
        require(folder.parentFile == owner(call).canonicalFile)
        return folder
    }

    private fun part(call: MethodCall): String {
        val name = call.argument<String>("part") ?: error("Missing part")
        require(name in listOf("metadata", "image", "source_space", "source_reference", "source_logo"))
        return name
    }

    private fun associated(call: MethodCall, part: String): ByteArray =
        "${owner(call).name}/${project(call).name}/$part".toByteArray(Charsets.UTF_8)

    private fun write(call: MethodCall) {
        val part = part(call)
        val bytes = call.argument<ByteArray>("bytes") ?: error("Missing bytes")
        val limit = if (part == "metadata") 512 * 1024 else 16 * 1024 * 1024
        require(bytes.isNotEmpty() && bytes.size <= limit)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, key())
        cipher.updateAAD(associated(call, part))
        val encrypted = cipher.iv + cipher.doFinal(bytes)
        val directory = project(call)
        require(directory.isDirectory || directory.mkdirs())
        val atomic = AtomicFile(File(directory, "$part.enc"))
        val stream = atomic.startWrite()
        try {
            stream.write(encrypted)
            atomic.finishWrite(stream)
        } catch (error: Exception) {
            atomic.failWrite(stream)
            throw error
        }
    }

    private fun read(call: MethodCall): ByteArray? {
        val part = part(call)
        val file = File(project(call), "$part.enc")
        val atomic = AtomicFile(file)
        if (!file.exists() && !File(file.path + ".bak").exists()) return null
        val limit = if (part == "metadata") 512 * 1024 else 16 * 1024 * 1024
        val bytes = atomic.openRead().use {
            require(it.channel.size() <= limit.toLong() + 64)
            it.readBytes()
        }
        require(bytes.size in 29..(limit + 64))
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, bytes.copyOfRange(0, 12)))
        cipher.updateAAD(associated(call, part))
        return cipher.doFinal(bytes.copyOfRange(12, bytes.size))
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (closed) { result.error("project_storage_closed", null, null); return }
        io.execute {
            try {
                val value: Any? = when (call.method) {
                    "list" -> owner(call).listFiles()?.filter {
                        it.isDirectory && it.name.matches(Regex("[a-zA-Z0-9_-]{1,100}"))
                    }?.map { it.name } ?: emptyList<String>()
                    "read" -> read(call)
                    "write" -> { write(call); true }
                    "delete" -> {
                        val directory = project(call)
                        for (part in listOf("metadata", "image", "source_space", "source_reference", "source_logo")) {
                            AtomicFile(File(directory, "$part.enc")).delete()
                        }
                        require(!directory.exists() || directory.delete())
                        true
                    }
                    else -> error("Unknown project operation")
                }
                activity.runOnUiThread { if (!closed) result.success(value) }
            } catch (_: Exception) {
                // Never log user metadata, image bytes, owner IDs or keystore details.
                activity.runOnUiThread { if (!closed) result.error("project_storage_failed", null, null) }
            }
        }
    }

    fun close() {
        closed = true
        channel.setMethodCallHandler(null)
        io.shutdown()
    }
}
