package app.utils.switchly.datapack

/** A notification the data pack wants to show. [key] makes each one fire once per cycle. */
enum class DataPackAlert(val key: String) {
    THRESHOLD("threshold"),
    USED_UP("used_up"),
    EXPIRING("expiring"),
}

/** Decides which alerts are due. Pure, so the hourly check and tests share it. */
object DataPackAlertRules {
    /**
     * Alerts due now that haven't been sent this cycle. [sent] holds keys already sent for
     * `status.cycleStart`; threshold keys include the percent so lowering it alerts again.
     */
    fun due(config: DataPackConfig, status: DataPackStatus, now: Long, sent: Set<String>): List<Pair<DataPackAlert, String>> {
        if (!config.alertsEnabled || status.expired) return emptyList()
        val out = mutableListOf<Pair<DataPackAlert, String>>()
        if (status.usedUp) {
            out += DataPackAlert.USED_UP to DataPackAlert.USED_UP.key
        } else if (status.percentUsed >= config.alertPercent) {
            out += DataPackAlert.THRESHOLD to "${DataPackAlert.THRESHOLD.key}_${config.alertPercent}"
        }
        val msLeft = status.expiresAt - now
        if (!status.usedUp && msLeft in 1..DataPackMath.DAY_MS) {
            out += DataPackAlert.EXPIRING to DataPackAlert.EXPIRING.key
        }
        return out.filter { it.second !in sent }
    }

    /** Stored as "<cycleStart>|key1,key2". Keys from an older cycle are dropped. */
    fun decodeSent(raw: String?, cycleStart: Long): Set<String> {
        if (raw.isNullOrBlank()) return emptySet()
        val parts = raw.split("|", limit = 2)
        if (parts.size != 2 || parts[0].toLongOrNull() != cycleStart) return emptySet()
        return parts[1].split(",").filter { it.isNotBlank() }.toSet()
    }

    fun encodeSent(cycleStart: Long, keys: Set<String>): String = "$cycleStart|${keys.sorted().joinToString(",")}"
}
