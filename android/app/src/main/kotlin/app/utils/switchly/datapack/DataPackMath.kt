package app.utils.switchly.datapack

import org.json.JSONObject
import java.util.Locale
import kotlin.math.max

/**
 * A mobile data pack the user bought, as saved by Flutter under `PrefKeys.DATA_PACK_CONFIG`.
 *
 * [adjustmentBytes] corrects the phone's own count to match the operator's (the two never
 * agree exactly, and a pack set up mid-way has usage the phone counted before Switchly knew
 * about it). It only applies to the cycle that started at [adjustmentCycleStart], so a
 * renewal starts again from zero.
 */
data class DataPackConfig(
    val name: String,
    val totalBytes: Long,
    val startedAtMillis: Long,
    val validityDays: Int,
    val autoRenew: Boolean = false,
    val alertsEnabled: Boolean = true,
    val alertPercent: Int = 80,
    val adjustmentBytes: Long = 0L,
    val adjustmentCycleStart: Long = 0L,
) {
    companion object {
        /** Null when [raw] is missing, malformed, or describes an unusable pack. */
        fun parse(raw: String?): DataPackConfig? {
            if (raw.isNullOrBlank()) return null
            return try {
                val o = JSONObject(raw)
                val config = DataPackConfig(
                    name = o.optString("name", ""),
                    totalBytes = o.optLong("totalBytes", 0L),
                    startedAtMillis = o.optLong("startedAt", 0L),
                    validityDays = o.optInt("validityDays", 0),
                    autoRenew = o.optBoolean("autoRenew", false),
                    alertsEnabled = o.optBoolean("alertsEnabled", true),
                    alertPercent = o.optInt("alertPercent", 80).coerceIn(1, 99),
                    adjustmentBytes = o.optLong("adjustmentBytes", 0L),
                    adjustmentCycleStart = o.optLong("adjustmentCycleStart", 0L),
                )
                if (config.totalBytes <= 0L || config.validityDays <= 0 || config.startedAtMillis <= 0L) {
                    null
                } else {
                    config
                }
            } catch (_: Exception) {
                null
            }
        }
    }
}

/** Where a pack stands at one moment. All sizes are bytes; times are epoch millis. */
data class DataPackStatus(
    val cycleStart: Long,
    val expiresAt: Long,
    val usedBytes: Long,
    val remainingBytes: Long,
    val totalBytes: Long,
    /** 0–100, rounded down, so "100" only shows once everything is used. */
    val percentUsed: Int,
    val expired: Boolean,
    /** Whole days until expiry, rounded up: 3 h left is "1 day". 0 once expired. */
    val daysLeft: Int,
    /** Remaining data spread evenly over the days left; 0 when expired. */
    val dailyBudgetBytes: Long,
) {
    val usedUp: Boolean get() = remainingBytes <= 0L
}

/** Pure calculations shared by the tile, alerts and the Flutter screen (via the channel). */
object DataPackMath {
    const val DAY_MS = 24L * 60 * 60 * 1000

    /**
     * Start of the cycle that contains [now]. Without auto-renew there is only one cycle.
     * With auto-renew, cycles repeat every `validityDays` from the original start.
     */
    fun cycleStart(config: DataPackConfig, now: Long): Long {
        if (!config.autoRenew || now <= config.startedAtMillis) return config.startedAtMillis
        val period = config.validityDays * DAY_MS
        val elapsedCycles = (now - config.startedAtMillis) / period
        return config.startedAtMillis + elapsedCycles * period
    }

    fun expiresAt(config: DataPackConfig, now: Long): Long =
        cycleStart(config, now) + config.validityDays * DAY_MS

    /** [measuredBytes] is what the phone counted on mobile data since [cycleStart]. */
    fun status(config: DataPackConfig, measuredBytes: Long, now: Long): DataPackStatus {
        val start = cycleStart(config, now)
        val end = start + config.validityDays * DAY_MS
        val adjustment = if (config.adjustmentCycleStart == start) config.adjustmentBytes else 0L
        val used = max(0L, max(0L, measuredBytes) + adjustment)
        val remaining = max(0L, config.totalBytes - used)
        val expired = !config.autoRenew && now >= end
        val msLeft = end - now
        val daysLeft = if (expired || msLeft <= 0) 0 else ((msLeft + DAY_MS - 1) / DAY_MS).toInt()
        val percent = ((used.toDouble() / config.totalBytes) * 100).toInt().coerceIn(0, 100)
        return DataPackStatus(
            cycleStart = start,
            expiresAt = end,
            usedBytes = used,
            remainingBytes = remaining,
            totalBytes = config.totalBytes,
            percentUsed = percent,
            expired = expired,
            daysLeft = daysLeft,
            dailyBudgetBytes = if (daysLeft > 0) remaining / daysLeft else 0L,
        )
    }

    /**
     * The adjustment that makes the pack show [remainingBytes] left right now, given what the
     * phone measured this cycle. Used when the user copies the operator's figure.
     */
    fun adjustmentFor(config: DataPackConfig, measuredBytes: Long, remainingBytes: Long): Long {
        val targetUsed = (config.totalBytes - remainingBytes).coerceIn(0L, config.totalBytes)
        return targetUsed - max(0L, measuredBytes)
    }

    /** "1.2 GB", "850 MB", "12 KB", "0 MB". Decimal units, as operators advertise packs. */
    fun formatBytes(bytes: Long): String {
        val b = max(0L, bytes)
        return when {
            b >= GB -> {
                val gb = b.toDouble() / GB
                if (gb >= 10) String.format(Locale.US, "%.0f GB", gb) else trimZero(String.format(Locale.US, "%.1f", gb)) + " GB"
            }
            b >= MB -> String.format(Locale.US, "%.0f MB", b.toDouble() / MB)
            b > 0 -> String.format(Locale.US, "%.0f KB", max(1.0, b.toDouble() / KB))
            else -> "0 MB"
        }
    }

    private fun trimZero(s: String) = if (s.endsWith(".0")) s.dropLast(2) else s

    const val KB = 1_000L
    const val MB = 1_000_000L
    const val GB = 1_000_000_000L
}
