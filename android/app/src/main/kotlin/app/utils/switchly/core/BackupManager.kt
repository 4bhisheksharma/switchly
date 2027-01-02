package app.utils.switchly.core

import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import app.utils.switchly.BuildConfig
import app.utils.switchly.datapack.DataPackAlerts
import app.utils.switchly.reminders.ReminderScheduler
import app.utils.switchly.tiles.TileRefresher
import app.utils.switchly.widgets.WidgetRefresher
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.zip.ZipEntry
import java.util.zip.ZipInputStream
import java.util.zip.ZipOutputStream

/**
 * Exports and restores all Switchly SharedPreferences configs alongside copied Payment QR images
 * inside a self-contained `.switchly` ZIP archive using Android Storage Access Framework URIs.
 */
object BackupManager {
    private const val FLUTTER_PREFS_FILE = "FlutterSharedPreferences"
    private const val FLUTTER_PREFIX = "flutter."
    private const val BACKUP_MANIFEST_ENTRY = "backup.json"
    private const val PAYMENT_QR_ARCHIVE_DIR = "payment_qr/"
    private const val PAYMENT_QR_LOCAL_DIR = "payment_qr"
    private const val FORMAT_VERSION = 1

    private const val MAX_ZIP_ENTRIES = 256
    private const val MAX_MANIFEST_BYTES = 5 * 1024 * 1024 // 5 MB
    private const val MAX_ASSET_BYTES = 25 * 1024 * 1024 // 25 MB per image

    private val excludedPrefKeys = setOf(
        "flutter.closed_testing_prompt_handled",
        "flutter.closed_testing_submitted_email",
        "flutter.closed_testing_submitted_at",
        "flutter.github_sunset_remind_at",
    )

    fun defaultBackupFilename(): String {
        val formatter = SimpleDateFormat("yyyyMMdd-HHmm", Locale.US)
        return "switchly-backup-${formatter.format(Date())}.switchly"
    }

    fun exportToUri(context: Context, destinationUri: Uri): Map<String, Any> {
        val prefs = context.getSharedPreferences(FLUTTER_PREFS_FILE, Context.MODE_PRIVATE)
        val allEntries = prefs.all

        val prefsJson = JSONObject()
        val qrAssetsToWrite = mutableListOf<Pair<String, File>>()
        var exportedPrefsCount = 0

        for ((rawKey, value) in allEntries) {
            if (rawKey in excludedPrefKeys || value == null) continue

            val encoded = encodePreferenceValue(rawKey, value, qrAssetsToWrite) ?: continue
            prefsJson.put(rawKey, encoded)
            exportedPrefsCount++
        }

        val (quickTextsCount, paymentQrCount, remindersCount, profilesCount) =
            summarizePreferences(prefsJson, qrAssetsToWrite.size)

        val nowIso = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'", Locale.US).apply {
            timeZone = TimeZone.getTimeZone("UTC")
        }.format(Date())

        val versionLabel = try {
            val pInfo = context.packageManager.getPackageInfo(context.packageName, 0)
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pInfo.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                pInfo.versionCode.toLong()
            }
            "${pInfo.versionName ?: BuildConfig.VERSION_NAME}+$code"
        } catch (_: Exception) {
            "${BuildConfig.VERSION_NAME}+${BuildConfig.VERSION_CODE}"
        }

        val manifest = JSONObject().apply {
            put("formatVersion", FORMAT_VERSION)
            put("appId", context.packageName)
            put("appVersion", versionLabel)
            put("exportedAt", nowIso)
            put("prefs", prefsJson)
        }

        val outStream = context.contentResolver.openOutputStream(destinationUri, "wt")
            ?: context.contentResolver.openOutputStream(destinationUri)
            ?: throw IllegalStateException("Could not open destination file for writing.")

        outStream.use { rawOut ->
            ZipOutputStream(BufferedOutputStream(rawOut)).use { zip ->
                val manifestBytes = manifest.toString(2).toByteArray(Charsets.UTF_8)
                zip.putNextEntry(ZipEntry(BACKUP_MANIFEST_ENTRY))
                zip.write(manifestBytes)
                zip.closeEntry()

                val buffer = ByteArray(8192)
                for ((archivePath, file) in qrAssetsToWrite) {
                    if (!file.isFile) continue
                    zip.putNextEntry(ZipEntry(archivePath))
                    FileInputStream(file).use { input ->
                        var read: Int
                        while (input.read(buffer).also { read = it } != -1) {
                            zip.write(buffer, 0, read)
                        }
                    }
                    zip.closeEntry()
                }
            }
        }

        return mapOf(
            "status" to "exported",
            "prefsCount" to exportedPrefsCount,
            "quickTextsCount" to quickTextsCount,
            "paymentQrCount" to paymentQrCount,
            "remindersCount" to remindersCount,
            "profilesCount" to profilesCount,
        )
    }

    fun importFromUri(context: Context, sourceUri: Uri): Map<String, Any> {
        val stagingDir = File(context.cacheDir, "backup_import_${System.currentTimeMillis()}").apply {
            mkdirs()
        }

        try {
            var manifestString: String? = null
            val stagedAssets = mutableMapOf<String, File>()

            val rawIn = context.contentResolver.openInputStream(sourceUri)
                ?: throw IllegalStateException("Could not open selected backup file.")

            rawIn.use { stream ->
                ZipInputStream(BufferedInputStream(stream)).use { zip ->
                    var entryCount = 0
                    var entry = zip.nextEntry
                    while (entry != null) {
                        entryCount++
                        if (entryCount > MAX_ZIP_ENTRIES) {
                            throw IllegalArgumentException("Backup archive exceeds maximum entry limit.")
                        }
                        if (!entry.isDirectory) {
                            val name = entry.name.replace('\\', '/')
                            if (name.startsWith("/") || name.contains("..")) {
                                throw SecurityException("Invalid archive path: $name")
                            }
                            if (name == BACKUP_MANIFEST_ENTRY) {
                                manifestString = readBoundedText(zip, MAX_MANIFEST_BYTES)
                            } else if (name.startsWith(PAYMENT_QR_ARCHIVE_DIR)) {
                                val fileName = sanitizeFileName(name.removePrefix(PAYMENT_QR_ARCHIVE_DIR))
                                if (fileName.isNotEmpty()) {
                                    val stagedFile = File(stagingDir, fileName)
                                    writeBoundedFile(zip, stagedFile, MAX_ASSET_BYTES)
                                    stagedAssets[fileName] = stagedFile
                                }
                            }
                        }
                        zip.closeEntry()
                        entry = zip.nextEntry
                    }
                }
            }

            val rawManifest = manifestString
                ?: throw IllegalArgumentException("Selected file is not a valid Switchly backup (missing backup.json).")

            val manifest = try {
                JSONObject(rawManifest)
            } catch (_: Exception) {
                throw IllegalArgumentException("Backup metadata is corrupted or unreadable.")
            }

            val formatVersion = manifest.optInt("formatVersion", -1)
            if (formatVersion < 1 || formatVersion > FORMAT_VERSION) {
                throw IllegalArgumentException("Unsupported backup version: $formatVersion")
            }

            val prefsJson = manifest.optJSONObject("prefs")
                ?: throw IllegalArgumentException("Backup is missing preferences data.")

            // Copy staged QR images into app's private files/payment_qr dir and rewrite paths.
            val qrTargetDir = File(context.filesDir, PAYMENT_QR_LOCAL_DIR).apply { mkdirs() }
            val restoredQrCount = rebindPaymentQrPaths(prefsJson, stagedAssets, qrTargetDir)

            // Apply all validated preferences atomically while preserving local closed-testing gating state.
            val prefs = context.getSharedPreferences(FLUTTER_PREFS_FILE, Context.MODE_PRIVATE)
            val preservedTestingKeys = prefs.all.filterKeys { it in excludedPrefKeys }
            val editor = prefs.edit()
            editor.clear()
            restorePreservedKeys(editor, preservedTestingKeys)

            var restoredPrefsCount = 0
            val keys = prefsJson.keys()
            while (keys.hasNext()) {
                val rawKey = keys.next()
                if (rawKey in excludedPrefKeys) continue
                val entryObj = prefsJson.optJSONObject(rawKey) ?: continue
                if (applyPreferenceEntry(editor, rawKey, entryObj)) {
                    restoredPrefsCount++
                }
            }

            if (!editor.commit()) {
                throw IllegalStateException("Failed to write restored preferences to storage.")
            }

            // Re-sync native Android alarms, tiles, and home widgets with restored state.
            try {
                ReminderScheduler.syncAll(context)
            } catch (_: Exception) {}
            try {
                DataPackAlerts.sync(context)
            } catch (_: Exception) {}
            try {
                TileRefresher.refreshAll(context)
            } catch (_: Exception) {}
            try {
                WidgetRefresher.refreshAll(context)
            } catch (_: Exception) {}

            val (quickTextsCount, _, remindersCount, profilesCount) =
                summarizePreferences(prefsJson, restoredQrCount)

            return mapOf(
                "status" to "imported",
                "prefsCount" to restoredPrefsCount,
                "quickTextsCount" to quickTextsCount,
                "paymentQrCount" to restoredQrCount,
                "remindersCount" to remindersCount,
                "profilesCount" to profilesCount,
            )
        } finally {
            stagingDir.deleteRecursively()
        }
    }

    private fun encodePreferenceValue(
        rawKey: String,
        value: Any,
        qrAssetsOut: MutableList<Pair<String, File>>,
    ): JSONObject? {
        if (rawKey == FLUTTER_PREFIX + PrefKeys.PAYMENT_QRS && value is String) {
            val rewritten = encodePaymentQrList(value, qrAssetsOut)
            return JSONObject().apply {
                put("type", "string")
                put("value", rewritten)
            }
        }
        return when (value) {
            is String -> JSONObject().apply {
                put("type", "string")
                put("value", value)
            }
            is Boolean -> JSONObject().apply {
                put("type", "bool")
                put("value", value)
            }
            is Int -> JSONObject().apply {
                put("type", "int")
                put("value", value)
            }
            is Long -> JSONObject().apply {
                put("type", "long")
                put("value", value)
            }
            is Float -> JSONObject().apply {
                put("type", "float")
                put("value", value.toDouble())
            }
            is Set<*> -> JSONObject().apply {
                put("type", "stringSet")
                val arr = JSONArray()
                value.filterIsInstance<String>().forEach { arr.put(it) }
                put("value", arr)
            }
            else -> null
        }
    }

    private fun encodePaymentQrList(
        rawJson: String,
        qrAssetsOut: MutableList<Pair<String, File>>,
    ): String {
        val sourceArray = try {
            JSONArray(rawJson)
        } catch (_: Exception) {
            return rawJson
        }
        val outArray = JSONArray()
        val usedFileNames = mutableSetOf<String>()

        for (i in 0 until sourceArray.length()) {
            val item = sourceArray.optJSONObject(i) ?: continue
            val id = item.optString("id")
            val name = item.optString("name")
            val oldPath = item.optString("path")
            val file = File(oldPath)
            val clone = JSONObject().apply {
                put("id", id)
                put("name", name)
                put("path", oldPath)
            }
            if (file.isFile) {
                var baseName = sanitizeFileName(file.name)
                if (baseName.isEmpty()) baseName = "${sanitizeFileName(id).ifEmpty { "qr_$i" }}.png"
                if (baseName in usedFileNames) {
                    val ext = baseName.substringAfterLast('.', "png")
                    baseName = "${sanitizeFileName(id).ifEmpty { "qr" }}_$i.$ext"
                }
                usedFileNames.add(baseName)
                val archivePath = PAYMENT_QR_ARCHIVE_DIR + baseName
                clone.put("archiveFile", baseName)
                qrAssetsOut.add(archivePath to file)
            }
            outArray.put(clone)
        }
        return outArray.toString()
    }

    private fun rebindPaymentQrPaths(
        prefsJson: JSONObject,
        stagedAssets: Map<String, File>,
        qrTargetDir: File,
    ): Int {
        val qrPrefKey = FLUTTER_PREFIX + PrefKeys.PAYMENT_QRS
        val entryObj = prefsJson.optJSONObject(qrPrefKey) ?: return 0
        val rawJson = entryObj.optString("value", "")
        if (rawJson.isBlank()) return 0

        val array = try {
            JSONArray(rawJson)
        } catch (_: Exception) {
            return 0
        }

        val reboundArray = JSONArray()
        var restoredCount = 0
        val buffer = ByteArray(8192)

        for (i in 0 until array.length()) {
            val item = array.optJSONObject(i) ?: continue
            val id = item.optString("id")
            val name = item.optString("name")
            val oldPath = item.optString("path")
            val candidateName = sanitizeFileName(
                item.optString("archiveFile").ifBlank { File(oldPath).name },
            )
            val stagedFile = stagedAssets[candidateName]
            if (stagedFile != null && stagedFile.isFile) {
                val targetName = candidateName.ifEmpty {
                    "${sanitizeFileName(id).ifEmpty { "qr_$i" }}.png"
                }
                val destFile = File(qrTargetDir, targetName)
                FileInputStream(stagedFile).use { input ->
                    FileOutputStream(destFile).use { output ->
                        var read: Int
                        while (input.read(buffer).also { read = it } != -1) {
                            output.write(buffer, 0, read)
                        }
                    }
                }
                reboundArray.put(
                    JSONObject().apply {
                        put("id", id)
                        put("name", name)
                        put("path", destFile.absolutePath)
                    },
                )
                restoredCount++
            }
        }

        entryObj.put("value", reboundArray.toString())
        return restoredCount
    }

    private fun applyPreferenceEntry(
        editor: SharedPreferences.Editor,
        rawKey: String,
        entry: JSONObject,
    ): Boolean {
        return when (entry.optString("type")) {
            "string" -> {
                editor.putString(rawKey, entry.optString("value"))
                true
            }
            "bool" -> {
                editor.putBoolean(rawKey, entry.optBoolean("value"))
                true
            }
            "int" -> {
                editor.putInt(rawKey, entry.optInt("value"))
                true
            }
            "long" -> {
                editor.putLong(rawKey, entry.optLong("value"))
                true
            }
            "float" -> {
                editor.putFloat(rawKey, entry.optDouble("value").toFloat())
                true
            }
            "stringSet" -> {
                val arr = entry.optJSONArray("value") ?: JSONArray()
                val set = mutableSetOf<String>()
                for (i in 0 until arr.length()) {
                    set.add(arr.optString(i))
                }
                editor.putStringSet(rawKey, set)
                true
            }
            else -> false
        }
    }

    private fun restorePreservedKeys(
        editor: SharedPreferences.Editor,
        preserved: Map<String, Any?>,
    ) {
        for ((key, value) in preserved) {
            when (value) {
                is String -> editor.putString(key, value)
                is Boolean -> editor.putBoolean(key, value)
                is Int -> editor.putInt(key, value)
                is Long -> editor.putLong(key, value)
                is Float -> editor.putFloat(key, value)
            }
        }
    }

    private fun summarizePreferences(
        prefsJson: JSONObject,
        qrCount: Int,
    ): List<Int> {
        fun arrayCount(prefKey: String): Int {
            val raw = prefsJson.optJSONObject(FLUTTER_PREFIX + prefKey)?.optString("value") ?: return 0
            return try {
                JSONArray(raw).length()
            } catch (_: Exception) {
                0
            }
        }
        return listOf(
            arrayCount(PrefKeys.QUICK_TEXTS),
            qrCount,
            arrayCount(PrefKeys.REMINDERS),
            arrayCount(PrefKeys.PROFILES),
        )
    }

    private fun sanitizeFileName(raw: String): String {
        val base = raw.substringAfterLast('/').substringAfterLast('\\').trim()
        if (base.isEmpty() || base == "." || base == "..") return ""
        return base.replace(Regex("[^A-Za-z0-9._-]"), "_")
    }

    private fun readBoundedText(zip: ZipInputStream, maxBytes: Int): String {
        val out = ByteArrayOutputStream()
        val buffer = ByteArray(8192)
        var total = 0
        var read: Int
        while (zip.read(buffer).also { read = it } != -1) {
            total += read
            if (total > maxBytes) {
                throw IllegalArgumentException("Backup metadata exceeds maximum size.")
            }
            out.write(buffer, 0, read)
        }
        return out.toString(Charsets.UTF_8.name())
    }

    private fun writeBoundedFile(zip: ZipInputStream, target: File, maxBytes: Int) {
        val buffer = ByteArray(8192)
        var total = 0
        FileOutputStream(target).use { out ->
            var read: Int
            while (zip.read(buffer).also { read = it } != -1) {
                total += read
                if (total > maxBytes) {
                    throw IllegalArgumentException("Backup asset exceeds maximum allowed size.")
                }
                out.write(buffer, 0, read)
            }
        }
    }
}
