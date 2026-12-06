package app.utils.switchly.notifications

import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.provider.Settings
import android.util.Log
import app.utils.switchly.core.PrefKeys
import app.utils.switchly.core.SharedConfig
import app.utils.switchly.tiles.NotificationVaultTile
import app.utils.switchly.tiles.TileRefresher
import org.json.JSONArray
import org.json.JSONObject

data class VaultConfig(
    val enabled: Boolean = true,
    val retentionDays: Int = 7,
    val excludedPackages: Set<String> = emptySet(),
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("enabled", enabled)
        put("retentionDays", retentionDays)
        put("excludedPackages", JSONArray(excludedPackages.sorted()))
    }

    fun toMap(): Map<String, Any> = mapOf(
        "enabled" to enabled,
        "retentionDays" to retentionDays,
        "excludedPackages" to excludedPackages.sorted(),
    )

    companion object {
        fun fromJson(raw: String?): VaultConfig {
            if (raw.isNullOrBlank()) return VaultConfig()
            return try {
                val obj = JSONObject(raw)
                val excludedArr = obj.optJSONArray("excludedPackages")
                val excluded = buildSet {
                    if (excludedArr != null) {
                        for (i in 0 until excludedArr.length()) {
                            val pkg = excludedArr.optString(i).trim()
                            if (pkg.isNotEmpty()) add(pkg)
                        }
                    }
                }
                val days = obj.optInt("retentionDays", 7).coerceIn(1, 30)
                VaultConfig(
                    enabled = obj.optBoolean("enabled", true),
                    retentionDays = days,
                    excludedPackages = excluded,
                )
            } catch (e: Exception) {
                Log.w("NotificationVault", "Invalid vault config", e)
                VaultConfig()
            }
        }
    }
}

data class VaultEntry(
    val id: Long,
    val packageName: String,
    val appName: String,
    val title: String,
    val body: String,
    val channelName: String?,
    val otpCode: String?,
    val postedAtMillis: Long,
    val dismissedAtMillis: Long,
    val removalReason: String,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "id" to id,
        "packageName" to packageName,
        "appName" to appName,
        "title" to title,
        "body" to body,
        "channelName" to channelName,
        "otpCode" to otpCode,
        "postedAtMillis" to postedAtMillis,
        "dismissedAtMillis" to dismissedAtMillis,
        "removalReason" to removalReason,
    )
}

data class VaultAppSummary(
    val packageName: String,
    val appName: String,
    val count: Int,
) {
    fun toMap(): Map<String, Any> = mapOf(
        "packageName" to packageName,
        "appName" to appName,
        "count" to count,
    )
}

/**
 * Offline configuration, permission checks, OTP extraction, and change notifications for
 * Switchly's Notification History Vault. All captured alerts stay strictly on-device.
 */
object NotificationVault {
    const val ACTION_VAULT_CHANGED = "app.utils.switchly.NOTIFICATION_VAULT_CHANGED"

    private val otpContextRegex = Regex(
        """\b(?:otp|one[- ]?time|verif(?:y|ication)|passcode|pass[- ]?code|pin|mpin|tpin|2fa|auth(?:entication)?|security\s+code|login\s+code|confirm(?:ation)?|secret\s+code)\b""",
        RegexOption.IGNORE_CASE,
    )

    // Matches 4-8 digit codes (optionally hyphen/space grouped like 123-456 or G-123456),
    // skipping decimals, currency values, slash-dates, or times (e.g. 12:30, Rs.1500, 12/05).
    private val otpTokenRegex = Regex(
        """(?<![\d.:/Rs₹$])(?:[A-Za-z]{1,2}-)?(\d{3}[-\s]\d{3}|\d{4,8})(?![\d.:/%])""",
    )

    fun hasAccess(context: Context): Boolean {
        val nm = context.getSystemService(NotificationManager::class.java) ?: return false
        val component = ComponentName(context, NotificationVaultService::class.java)
        return try {
            nm.isNotificationListenerAccessGranted(component)
        } catch (_: Exception) {
            val flat = component.flattenToString()
            val enabled = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            enabled.split(':').any { it.equals(flat, ignoreCase = true) }
        }
    }

    fun openAccessSettings(context: Context): Boolean {
        val component = ComponentName(context, NotificationVaultService::class.java)
        val intents = buildList {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                add(
                    Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).apply {
                        putExtra(Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME, component.flattenToString())
                    },
                )
            }
            add(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
            add(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = android.net.Uri.fromParts("package", context.packageName, null)
                },
            )
        }
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }
        return false
    }

    fun getConfig(context: Context): VaultConfig =
        VaultConfig.fromJson(SharedConfig.getString(context, PrefKeys.NOTIFICATION_VAULT_CONFIG))

    fun saveConfig(context: Context, config: VaultConfig) {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        prefs.edit()
            .putString("flutter." + PrefKeys.NOTIFICATION_VAULT_CONFIG, config.toJson().toString())
            .apply()
        NotificationVaultDb.get(context).pruneExpired(config.retentionDays)
        notifyChanged(context)
    }

    fun notifyChanged(context: Context) {
        context.sendBroadcast(
            Intent(ACTION_VAULT_CHANGED).setPackage(context.packageName),
        )
        TileRefresher.refresh(context, NotificationVaultTile::class.java)
    }

    /**
     * Extracts a likely OTP/verification code if the notification explicitly mentions OTP or verification
     * keywords. Returns digits only (e.g. "123-456" -> "123456"), or null when none matches safely.
     */
    fun extractOtp(title: String, body: String): String? {
        val combined = "$title\n$body"
        if (!otpContextRegex.containsMatchIn(combined)) return null

        val match = otpTokenRegex.find(combined) ?: return null
        val digits = match.groupValues[1].filter(Char::isDigit)
        if (digits.length !in 4..8) return null
        return digits
    }

    fun reasonLabel(reason: String): String = when (reason) {
        "swiped" -> "Swiped away"
        "cleared_all" -> "Cleared all"
        "tapped" -> "Opened"
        "app_cleared" -> "Cleared by app"
        "timeout" -> "Timed out"
        "snoozed" -> "Snoozed"
        else -> "Dismissed"
    }
}
