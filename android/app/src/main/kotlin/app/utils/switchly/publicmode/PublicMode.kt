package app.utils.switchly.publicmode

import android.app.Activity
import android.app.AppOpsManager
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.os.Process
import android.provider.Settings
import android.util.Log
import android.widget.Toast
import java.util.Locale
import app.utils.switchly.core.PrefKeys
import app.utils.switchly.core.SharedConfig
import app.utils.switchly.display.Grayscale
import app.utils.switchly.network.WirelessDebugging
import app.utils.switchly.profiles.Profiles
import app.utils.switchly.tiles.TileRefresher
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

data class PublicModeConfig(
    val timeoutMinutes: Int = 10,
    val hiddenTiles: List<String> = PublicMode.DEFAULT_HIDDEN_TILES,
    val blockedPackages: List<String> = emptyList(),
    val enableDnd: Boolean = true,
    val enableGrayscale: Boolean = false,
    val pin: String? = null,
)

object PublicMode {
    private const val TAG = "PublicMode"
    private const val ACTIVE_KEY = "public_mode_active"
    private const val ENDS_AT_KEY = "public_mode_ends_at"
    private const val SNAPSHOT_KEY = "public_mode_snapshot"

    /** Hidden unless the user chose otherwise. Keep in sync with public_mode_models.dart. */
    val DEFAULT_HIDDEN_TILES = listOf(
        "payment_qr", "quick_texts", "wireless_debugging", "notification_vault", "balance_check",
    )

    fun isActive(context: Context): Boolean =
        SharedConfig.nativeState(context).getBoolean(ACTIVE_KEY, false)

    /** Whether the tile [id], and any screen it opens, is off limits right now. */
    fun isTileHidden(context: Context, id: String): Boolean =
        isActive(context) && id in config(context).hiddenTiles

    /**
     * For pop-up screens that widgets can open directly: closes [activity] and returns true
     * when Public Mode hides the tile it belongs to.
     */
    fun finishIfHidden(activity: Activity, id: String): Boolean {
        if (!isTileHidden(activity, id)) return false
        Toast.makeText(activity, "Hidden while Public Mode is on", Toast.LENGTH_SHORT).show()
        activity.finish()
        return true
    }

    fun endsAt(context: Context): Long =
        SharedConfig.nativeState(context).getLong(ENDS_AT_KEY, 0L)

    fun config(context: Context): PublicModeConfig {
        val raw = SharedConfig.getString(context, PrefKeys.PUBLIC_MODE_CONFIG) ?: return PublicModeConfig()
        return try {
            val json = JSONObject(raw)
            val hiddenArray = json.optJSONArray("hiddenTiles")
            val hiddenList = mutableListOf<String>()
            if (hiddenArray != null) {
                for (i in 0 until hiddenArray.length()) {
                    hiddenList.add(hiddenArray.getString(i))
                }
            } else {
                hiddenList.addAll(DEFAULT_HIDDEN_TILES)
            }

            val blockedArray = json.optJSONArray("blockedPackages")
            val blockedList = mutableListOf<String>()
            if (blockedArray != null) {
                for (i in 0 until blockedArray.length()) {
                    blockedList.add(blockedArray.getString(i))
                }
            }

            PublicModeConfig(
                timeoutMinutes = json.optInt("timeoutMinutes", 10),
                hiddenTiles = hiddenList,
                blockedPackages = blockedList,
                enableDnd = json.optBoolean("enableDnd", true),
                enableGrayscale = json.optBoolean("enableGrayscale", false),
                pin = json.optString("pin").takeIf { it.isNotBlank() },
            )
        } catch (e: JSONException) {
            Log.w(TAG, "Error parsing PublicModeConfig", e)
            PublicModeConfig()
        }
    }

    @Suppress("DEPRECATION")
    fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return false
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        } else {
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                Process.myUid(),
                context.packageName,
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun openUsageAccess(context: Context) {
        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
            data = Uri.parse("package:${context.packageName}")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        try {
            context.startActivity(intent)
        } catch (_: Exception) {
            context.startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            })
        }
    }

    fun canDrawOverlays(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            Settings.canDrawOverlays(context)
        } else {
            true
        }
    }

    fun isXiaomiOrMiui(): Boolean {
        val manufacturer = Build.MANUFACTURER.lowercase(Locale.ROOT)
        val brand = Build.BRAND.lowercase(Locale.ROOT)
        if (manufacturer.contains("xiaomi") || brand.contains("xiaomi") ||
            brand.contains("redmi") || brand.contains("poco")) {
            return true
        }
        return !getSystemProperty("ro.miui.ui.version.name").isNullOrBlank()
    }

    private fun getSystemProperty(key: String): String? {
        return try {
            val c = Class.forName("android.os.SystemProperties")
            val get = c.getMethod("get", String::class.java)
            get.invoke(c, key) as? String
        } catch (_: Exception) {
            null
        }
    }

    fun hasMiuiBackgroundPopupPermission(context: Context): Boolean {
        if (!isXiaomiOrMiui()) return true
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as? AppOpsManager ?: return true
        return try {
            val method = AppOpsManager::class.java.getMethod(
                "checkOpNoThrow",
                Int::class.javaPrimitiveType,
                Int::class.javaPrimitiveType,
                String::class.java
            )
            // 10021 is MIUI's OP_BACKGROUND_START_ACTIVITY (Display pop-up windows while running in the background)
            val mode = method.invoke(appOps, 10021, Process.myUid(), context.packageName) as Int
            mode == AppOpsManager.MODE_ALLOWED
        } catch (_: Exception) {
            true
        }
    }

    fun openMiuiPermissions(context: Context): Boolean {
        val intents = listOf(
            Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.PermissionsEditorActivity")
                putExtra("extra_pkgname", context.packageName)
            },
            Intent("miui.intent.action.APP_PERM_EDITOR").apply {
                setClassName("com.miui.securitycenter", "com.miui.permcenter.permissions.AppPermissionsEditorActivity")
                putExtra("extra_pkgname", context.packageName)
            },
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", context.packageName, null)
            }
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }
        return false
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return true
            return pm.isIgnoringBatteryOptimizations(context.packageName)
        }
        return true
    }

    fun requestIgnoreBatteryOptimizations(context: Context): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intents = listOf(
                Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                    data = Uri.parse("package:${context.packageName}")
                },
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
            )
            for (intent in intents) {
                try {
                    intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    context.startActivity(intent)
                    return true
                } catch (_: Exception) {}
            }
        }
        return false
    }

    fun openAutostartSettings(context: Context): Boolean {
        val intents = listOf(
            // Xiaomi / Redmi / POCO
            Intent().apply {
                component = ComponentName("com.miui.securitycenter", "com.miui.permcenter.autostart.AutoStartManagementActivity")
            },
            // Oppo / Realme
            Intent().apply {
                component = ComponentName("com.coloros.safecenter", "com.coloros.safecenter.permission.startup.StartupAppListActivity")
            },
            Intent().apply {
                component = ComponentName("com.coloros.safecenter", "com.coloros.safecenter.startupapp.StartupAppListActivity")
            },
            // Vivo
            Intent().apply {
                component = ComponentName("com.iqoo.secure", "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity")
            },
            Intent().apply {
                component = ComponentName("com.vivo.permissionmanager", "com.vivo.permissionmanager.activity.BgStartUpManagerActivity")
            },
            // Huawei / Honor
            Intent().apply {
                component = ComponentName("com.huawei.systemmanager", "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity")
            },
            // Samsung
            Intent().apply {
                component = ComponentName("com.samsung.android.lool", "com.samsung.android.sm.battery.ui.BatteryActivity")
            },
            // Generic fallback: App details
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", context.packageName, null)
            }
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }
        return false
    }

    fun openOverlaySettings(context: Context) {
        if (isXiaomiOrMiui()) {
            if (openMiuiPermissions(context)) return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                context.startActivity(intent)
            } catch (_: Exception) {
                context.startActivity(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                })
            }
        }
    }

    fun hasDndAccess(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.isNotificationPolicyAccessGranted == true
        } else {
            true
        }
    }

    fun openDndSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val intent = Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                context.startActivity(intent)
            } catch (e: Exception) {
                Log.w(TAG, "Cannot open DND settings", e)
            }
        }
    }

    /**
     * Activates Public Mode:
     * 1. Snapshots current active profile and system settings.
     * 2. Enables requested protection settings (DND, grayscale, etc.).
     * 3. Calculates timeout and persists active state.
     * 4. Starts the foreground monitoring service.
     */
    fun activate(context: Context, cfg: PublicModeConfig? = null): Boolean {
        val currentCfg = cfg ?: config(context)
        val state = SharedConfig.nativeState(context)

        // Snapshot current settings to restore later
        val snapshot = JSONObject()
        val activeProfileId = Profiles.activeId(context)
        if (activeProfileId != null) {
            snapshot.put("profileId", activeProfileId)
        }

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && nm != null && nm.isNotificationPolicyAccessGranted) {
            snapshot.put("dndFilter", nm.currentInterruptionFilter)
        }

        snapshot.put("grayscale", Grayscale.isOn(context))
        snapshot.put("wirelessDebugging", WirelessDebugging.isOn(context))

        state.edit().putString(SNAPSHOT_KEY, snapshot.toString()).apply()

        // Apply Protection settings
        if (currentCfg.enableDnd && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && nm != null && nm.isNotificationPolicyAccessGranted) {
            try {
                nm.setInterruptionFilter(NotificationManager.INTERRUPTION_FILTER_PRIORITY)
            } catch (e: Exception) {
                Log.w(TAG, "Failed setting DND filter", e)
            }
        }

        if (currentCfg.enableGrayscale) {
            Grayscale.set(context, true)
        }

        if (WirelessDebugging.isOn(context)) {
            WirelessDebugging.set(context, false)
        }

        val endsAt = if (currentCfg.timeoutMinutes > 0) {
            System.currentTimeMillis() + (currentCfg.timeoutMinutes * 60_000L)
        } else {
            0L
        }

        state.edit()
            .putBoolean(ACTIVE_KEY, true)
            .putLong(ENDS_AT_KEY, endsAt)
            .apply()

        // Start Foreground monitoring service
        val serviceIntent = Intent(context, PublicModeService::class.java).apply {
            action = PublicModeService.ACTION_START
            putExtra(PublicModeService.EXTRA_ENDS_AT, endsAt)
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent)
            } else {
                context.startService(serviceIntent)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed starting PublicModeService", e)
        }

        TileRefresher.refreshAll(context)
        return true
    }

    /**
     * Deactivates Public Mode and restores previous profile or individual settings.
     */
    fun deactivate(context: Context): Boolean {
        val state = SharedConfig.nativeState(context)
        val snapshotStr = state.getString(SNAPSHOT_KEY, null)
        val snapshot = snapshotStr?.let {
            try { JSONObject(it) } catch (_: Exception) { null }
        }

        // 1. If a profile was active before, restore it
        val prevProfileId = if (snapshot?.has("profileId") == true) snapshot.getString("profileId") else null
        if (!prevProfileId.isNullOrBlank()) {
            val allProfiles = Profiles.all(context)
            val profile = allProfiles.firstOrNull { it.id == prevProfileId }
            if (profile != null) {
                Profiles.apply(context, profile)
            }
        } else {
            // Restore individual settings
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && nm != null && nm.isNotificationPolicyAccessGranted) {
                val prevDnd = snapshot?.optInt("dndFilter", -1) ?: -1
                if (prevDnd != -1) {
                    try {
                        nm.setInterruptionFilter(prevDnd)
                    } catch (e: Exception) {
                        Log.w(TAG, "Failed to restore DND filter", e)
                    }
                }
            }

            if (snapshot?.has("grayscale") == true) {
                Grayscale.set(context, snapshot.getBoolean("grayscale"))
            }

            if (snapshot?.has("wirelessDebugging") == true) {
                WirelessDebugging.set(context, snapshot.getBoolean("wirelessDebugging"))
            }
        }

        // Stop Foreground monitoring service
        val stopIntent = Intent(context, PublicModeService::class.java).apply {
            action = PublicModeService.ACTION_STOP
        }
        try {
            context.stopService(stopIntent)
        } catch (e: Exception) {
            Log.e(TAG, "Failed stopping PublicModeService", e)
        }

        PublicModeOverlay.dismiss()

        state.edit()
            .putBoolean(ACTIVE_KEY, false)
            .putLong(ENDS_AT_KEY, 0L)
            .remove(SNAPSHOT_KEY)
            .apply()

        TileRefresher.refreshAll(context)
        return true
    }
}
