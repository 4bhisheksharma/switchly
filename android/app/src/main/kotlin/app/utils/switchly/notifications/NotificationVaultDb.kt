package app.utils.switchly.notifications

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

data class VaultQueryResult(
    val entries: List<VaultEntry>,
    val totalCount: Int,
    val otpCount: Int,
)

/**
 * Local offline SQLite store for dismissed notifications.
 * Kept strictly in private app storage; never synced or written to shared backup prefs.
 */
class NotificationVaultDb private constructor(context: Context) :
    SQLiteOpenHelper(context.applicationContext, DB_NAME, null, DB_VERSION) {

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE $TABLE_NOTIFICATIONS (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                app_name TEXT NOT NULL,
                title TEXT NOT NULL,
                body TEXT NOT NULL,
                channel_name TEXT,
                otp_code TEXT,
                posted_at INTEGER NOT NULL,
                dismissed_at INTEGER NOT NULL,
                removal_reason TEXT NOT NULL
            )
            """.trimIndent(),
        )
        db.execSQL("CREATE INDEX idx_vault_dismissed ON $TABLE_NOTIFICATIONS(dismissed_at DESC, id DESC)")
        db.execSQL("CREATE INDEX idx_vault_pkg_time ON $TABLE_NOTIFICATIONS(package_name, dismissed_at DESC)")
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) = Unit

    @Synchronized
    fun insert(
        packageName: String,
        appName: String,
        title: String,
        body: String,
        channelName: String?,
        otpCode: String?,
        postedAtMillis: Long,
        dismissedAtMillis: Long,
        removalReason: String,
        retentionDays: Int,
    ): Long {
        val db = writableDatabase

        // Avoid storing duplicate identical notifications dismissed in rapid bursts.
        val dedupWindowStart = dismissedAtMillis - DEDUP_WINDOW_MS
        db.rawQuery(
            """
            SELECT id FROM $TABLE_NOTIFICATIONS
            WHERE package_name = ? AND title = ? AND body = ? AND dismissed_at >= ?
            LIMIT 1
            """.trimIndent(),
            arrayOf(packageName, title, body, dedupWindowStart.toString()),
        ).use { cursor ->
            if (cursor.moveToFirst()) {
                return -1L
            }
        }

        val values = ContentValues().apply {
            put("package_name", packageName)
            put("app_name", appName)
            put("title", title)
            put("body", body)
            if (channelName != null) put("channel_name", channelName) else putNull("channel_name")
            if (otpCode != null) put("otp_code", otpCode) else putNull("otp_code")
            put("posted_at", postedAtMillis)
            put("dismissed_at", dismissedAtMillis)
            put("removal_reason", removalReason)
        }
        val rowId = db.insert(TABLE_NOTIFICATIONS, null, values)
        pruneLocked(db, retentionDays, dismissedAtMillis)
        return rowId
    }

    @Synchronized
    fun query(
        searchQuery: String? = null,
        packageName: String? = null,
        otpOnly: Boolean = false,
        limit: Int = 100,
        offset: Int = 0,
    ): VaultQueryResult {
        val db = readableDatabase
        val whereParts = mutableListOf<String>()
        val args = mutableListOf<String>()

        if (!packageName.isNullOrBlank()) {
            whereParts += "package_name = ?"
            args += packageName
        }
        if (otpOnly) {
            whereParts += "otp_code IS NOT NULL AND otp_code != ''"
        }
        val needle = searchQuery?.trim().orEmpty()
        if (needle.isNotEmpty()) {
            val escaped = escapeLike(needle.lowercase())
            val pattern = "%$escaped%"
            whereParts += "(" +
                "LOWER(title) LIKE ? ESCAPE '\\' OR " +
                "LOWER(body) LIKE ? ESCAPE '\\' OR " +
                "LOWER(app_name) LIKE ? ESCAPE '\\' OR " +
                "LOWER(package_name) LIKE ? ESCAPE '\\' OR " +
                "LOWER(COALESCE(otp_code, '')) LIKE ? ESCAPE '\\'" +
                ")"
            repeat(5) { args += pattern }
        }

        val whereClause = if (whereParts.isEmpty()) "" else "WHERE ${whereParts.joinToString(" AND ")}"
        val entries = mutableListOf<VaultEntry>()

        val sql = """
            SELECT id, package_name, app_name, title, body, channel_name, otp_code, posted_at, dismissed_at, removal_reason
            FROM $TABLE_NOTIFICATIONS
            $whereClause
            ORDER BY dismissed_at DESC, id DESC
            LIMIT ? OFFSET ?
        """.trimIndent()
        val queryArgs = (args + limit.coerceIn(1, 500).toString() + offset.coerceAtLeast(0).toString()).toTypedArray()

        db.rawQuery(sql, queryArgs).use { c ->
            while (c.moveToNext()) {
                entries += VaultEntry(
                    id = c.getLong(0),
                    packageName = c.getString(1),
                    appName = c.getString(2),
                    title = c.getString(3),
                    body = c.getString(4),
                    channelName = c.getString(5),
                    otpCode = c.getString(6),
                    postedAtMillis = c.getLong(7),
                    dismissedAtMillis = c.getLong(8),
                    removalReason = c.getString(9),
                )
            }
        }

        val totalCount = countLocked(db, null)
        val otpCount = countLocked(db, "otp_code IS NOT NULL AND otp_code != ''")
        return VaultQueryResult(entries = entries, totalCount = totalCount, otpCount = otpCount)
    }

    @Synchronized
    fun distinctApps(): List<VaultAppSummary> {
        val db = readableDatabase
        val result = mutableListOf<VaultAppSummary>()
        db.rawQuery(
            """
            SELECT package_name, MAX(app_name) AS app_name, COUNT(*) AS cnt, MAX(dismissed_at) AS latest
            FROM $TABLE_NOTIFICATIONS
            GROUP BY package_name
            ORDER BY latest DESC, app_name ASC
            """.trimIndent(),
            null,
        ).use { c ->
            while (c.moveToNext()) {
                result += VaultAppSummary(
                    packageName = c.getString(0),
                    appName = c.getString(1),
                    count = c.getInt(2),
                )
            }
        }
        return result
    }

    @Synchronized
    fun totalCount(): Int = countLocked(readableDatabase, null)

    @Synchronized
    fun deleteById(id: Long): Boolean {
        val deleted = writableDatabase.delete(
            TABLE_NOTIFICATIONS,
            "id = ?",
            arrayOf(id.toString()),
        )
        return deleted > 0
    }

    @Synchronized
    fun clearAll(): Int = writableDatabase.delete(TABLE_NOTIFICATIONS, null, null)

    @Synchronized
    fun pruneExpired(retentionDays: Int): Int =
        pruneLocked(writableDatabase, retentionDays, System.currentTimeMillis())

    private fun countLocked(db: SQLiteDatabase, where: String?): Int {
        val sql = if (where == null) {
            "SELECT COUNT(*) FROM $TABLE_NOTIFICATIONS"
        } else {
            "SELECT COUNT(*) FROM $TABLE_NOTIFICATIONS WHERE $where"
        }
        db.rawQuery(sql, null).use { c ->
            return if (c.moveToFirst()) c.getInt(0) else 0
        }
    }

    private fun pruneLocked(db: SQLiteDatabase, retentionDays: Int, nowMillis: Long): Int {
        val cutoff = nowMillis - retentionDays.coerceIn(1, 30) * 86_400_000L
        var removed = db.delete(
            TABLE_NOTIFICATIONS,
            "dismissed_at < ?",
            arrayOf(cutoff.toString()),
        )
        // Enforce bounded disk usage even under heavy notification traffic.
        val count = countLocked(db, null)
        if (count > MAX_ROWS) {
            val excess = count - MAX_ROWS
            db.execSQL(
                """
                DELETE FROM $TABLE_NOTIFICATIONS
                WHERE id IN (
                    SELECT id FROM $TABLE_NOTIFICATIONS
                    ORDER BY dismissed_at ASC, id ASC
                    LIMIT ?
                )
                """.trimIndent(),
                arrayOf(excess),
            )
            removed += excess
        }
        return removed
    }

    private fun escapeLike(value: String): String =
        value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")

    companion object {
        private const val DB_NAME = "notification_vault.db"
        private const val DB_VERSION = 1
        private const val TABLE_NOTIFICATIONS = "notifications"
        private const val DEDUP_WINDOW_MS = 5_000L
        private const val MAX_ROWS = 1500

        @Volatile
        private var instance: NotificationVaultDb? = null

        fun get(context: Context): NotificationVaultDb =
            instance ?: synchronized(this) {
                instance ?: NotificationVaultDb(context).also { instance = it }
            }
    }
}
