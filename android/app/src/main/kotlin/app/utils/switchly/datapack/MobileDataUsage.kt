package app.utils.switchly.datapack

import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.Drawable
import android.net.ConnectivityManager
import android.os.Process
import android.util.Log
import java.io.ByteArrayOutputStream

/** One row of the "which apps used my data" list. */
data class AppDataUsage(
    val uid: Int,
    val packageName: String?,
    val label: String,
    val bytes: Long,
    val icon: ByteArray?,
)

/**
 * Mobile data counted by Android itself (the same numbers as Settings > Network > Data usage).
 * Needs Usage Access (PACKAGE_USAGE_STATS), which Screen Time already asks for. Nothing leaves
 * the phone.
 */
object MobileDataUsage {
    private const val TAG = "MobileDataUsage"
    private const val ICON_PX = 96

    // ConnectivityManager.TYPE_MOBILE is deprecated for connectivity checks, but it is still
    // the network type NetworkStatsManager's summary queries take.
    @Suppress("DEPRECATION")
    private const val TYPE_MOBILE = ConnectivityManager.TYPE_MOBILE

    private fun manager(context: Context): NetworkStatsManager? =
        context.getSystemService(Context.NETWORK_STATS_SERVICE) as? NetworkStatsManager

    /** Bytes sent and received over mobile data on all SIMs between [start] and [end]. */
    fun totalBytes(context: Context, start: Long, end: Long): Long {
        if (end <= start) return 0L
        val nsm = manager(context) ?: return 0L
        return try {
            // subscriberId null = every mobile network; since Android 10 apps can't read the
            // subscriber id anyway, and Android ignores it for apps without carrier privileges.
            val bucket = nsm.querySummaryForDevice(TYPE_MOBILE, null, start, end)
            bucket.rxBytes + bucket.txBytes
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't read mobile data total", e)
            0L
        }
    }

    /** Mobile data per app between [start] and [end], largest first, at most [limit] rows. */
    fun byApp(context: Context, start: Long, end: Long, limit: Int = 20): List<AppDataUsage> {
        if (end <= start) return emptyList()
        val nsm = manager(context) ?: return emptyList()
        val perUid = HashMap<Int, Long>()
        try {
            val stats = nsm.querySummary(TYPE_MOBILE, null, start, end)
            val bucket = NetworkStats.Bucket()
            stats.use {
                while (it.hasNextBucket()) {
                    it.getNextBucket(bucket)
                    val bytes = bucket.rxBytes + bucket.txBytes
                    if (bytes > 0) perUid[bucket.uid] = (perUid[bucket.uid] ?: 0L) + bytes
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "Couldn't read per-app mobile data", e)
            return emptyList()
        }

        // Several uids can resolve to the same row (root, system and other system uids are all
        // "Android system"), so group by the resolved row before sorting and trimming.
        val pm = context.packageManager
        val rows = LinkedHashMap<String, AppDataUsage>()
        for ((uid, bytes) in perUid) {
            val row = resolve(pm, uid, bytes)
            val key = row.packageName ?: row.label
            val existing = rows[key]
            rows[key] = if (existing == null) row else existing.copy(bytes = existing.bytes + bytes)
        }
        return rows.values
            .sortedByDescending { it.bytes }
            .take(limit)
            .map { if (it.packageName != null && it.icon == null) withIcon(pm, it) else it }
    }

    /** Names a uid without loading its icon (icons are only loaded for rows that are shown). */
    private fun resolve(pm: PackageManager, uid: Int, bytes: Long): AppDataUsage {
        specialLabel(uid)?.let { return AppDataUsage(uid, null, it, bytes, null) }
        if (uid < Process.FIRST_APPLICATION_UID) return AppDataUsage(uid, null, "Android system", bytes, null)
        val pkg = try {
            pm.getPackagesForUid(uid)?.firstOrNull()
        } catch (_: Exception) {
            null
        }
        val info = pkg?.let {
            try {
                pm.getApplicationInfo(it, 0)
            } catch (_: Exception) {
                null
            }
        }
        // Apps sharing a uid (rare) are shown under the first one's name. Apps hidden by package
        // visibility, or uninstalled since, are grouped as "Other apps".
        return if (info != null) {
            AppDataUsage(uid, pkg, pm.getApplicationLabel(info).toString(), bytes, null)
        } else {
            AppDataUsage(uid, null, "Other apps", bytes, null)
        }
    }

    private fun withIcon(pm: PackageManager, row: AppDataUsage): AppDataUsage = try {
        row.copy(icon = iconPng(pm.getApplicationIcon(row.packageName!!)))
    } catch (_: Exception) {
        row
    }

    private fun specialLabel(uid: Int): String? = when (uid) {
        NetworkStats.Bucket.UID_REMOVED -> "Removed apps"
        NetworkStats.Bucket.UID_TETHERING -> "Hotspot & tethering"
        Process.SYSTEM_UID, 0 -> "Android system"
        else -> null
    }

    private fun iconPng(drawable: Drawable): ByteArray? = try {
        val bitmap = Bitmap.createBitmap(ICON_PX, ICON_PX, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, ICON_PX, ICON_PX)
        drawable.draw(Canvas(bitmap))
        ByteArrayOutputStream().use {
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, it)
            bitmap.recycle()
            it.toByteArray()
        }
    } catch (_: Exception) {
        null
    }
}
