package app.utils.switchly.channel

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.app.StatusBarManager
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.drawable.Icon
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.net.VpnService
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.annotation.RequiresApi
import androidx.core.content.FileProvider
import java.io.File
import app.utils.switchly.core.BackupManager
import app.utils.switchly.core.InstallSource
import app.utils.switchly.core.Permissions
import app.utils.switchly.core.SharedConfig
import app.utils.switchly.datapack.DataPack
import app.utils.switchly.datapack.DataPackAlerts
import app.utils.switchly.datapack.DataPackMath
import app.utils.switchly.datapack.MobileDataUsage
import app.utils.switchly.display.AnimationScale
import app.utils.switchly.display.FontScale
import app.utils.switchly.display.Grayscale
import app.utils.switchly.accessibility.SwitchlyAccessibilityService
import app.utils.switchly.dns.PrivateDns
import app.utils.switchly.network.LaunchableApps
import app.utils.switchly.network.WirelessDebugging
import app.utils.switchly.notifications.NotificationVault
import app.utils.switchly.notifications.NotificationVaultDb
import app.utils.switchly.notifications.VaultConfig
import app.utils.switchly.power.BatteryInfo
import app.utils.switchly.power.Caffeine
import app.utils.switchly.profiles.Profiles
import app.utils.switchly.publicmode.PublicMode
import app.utils.switchly.reminders.ReminderNotifier
import app.utils.switchly.reminders.ReminderScheduler
import app.utils.switchly.scanner.ScannerActivity
import app.utils.switchly.screentime.AppScreenTime
import app.utils.switchly.tiles.AppScreenTimeTile
import app.utils.switchly.tiles.AppScreenTimeTile2
import app.utils.switchly.tiles.AppScreenTimeTile3
import app.utils.switchly.tiles.AppScreenTimeTile4
import app.utils.switchly.tiles.TileRefresher
import app.utils.switchly.tiles.TileRegistry
import app.utils.switchly.tiles.VolumeTile
import app.utils.switchly.widgets.NepaliDateWidgetProvider
import app.utils.switchly.widgets.NepaliDateCompactWidgetProvider
import app.utils.switchly.widgets.PaymentQrWidgetProvider
import app.utils.switchly.widgets.QuickActionsWidgetProvider
import app.utils.switchly.widgets.VolumeWidgetProvider
import app.utils.switchly.widgets.VolumeCompactWidgetProvider
import app.utils.switchly.volume.VolumeController
import app.utils.switchly.widgets.WidgetRefresher
import android.appwidget.AppWidgetManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import kotlin.concurrent.thread

/** Native side of the `qs_toggles` channel. Mirrored by lib/core/platform/qs_channel.dart. */
class QsTogglesChannel(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, NAME).also { it.setMethodCallHandler(this) }
    private val mainHandler = Handler(Looper.getMainLooper())

    /** Route from the intent that cold-started the app, kept until Flutter asks for it. */
    private var pendingRoute: String? = null

    fun setInitialRoute(route: String?) {
        pendingRoute = route
    }

    /** Called for intents delivered to the running activity. */
    fun pushRoute(route: String) {
        channel.invokeMethod("onLaunchRoute", route)
    }

    /** Pushes live volume updates to Flutter while activity is in foreground. */
    fun pushVolumeChanged(levels: Map<String, Any>) {
        channel.invokeMethod("onVolumeChanged", levels)
    }

    /** Notifies Flutter when reminders change natively (alarm fired, Done/Snooze notification action). */
    fun pushRemindersChanged() {
        channel.invokeMethod("onRemindersChanged", null)
    }

    /** Notifies Flutter when local Notification Vault entries or settings change natively. */
    fun pushNotificationVaultChanged() {
        channel.invokeMethod("onNotificationVaultChanged", null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasWriteSecureSettings" -> result.success(Permissions.hasWriteSecureSettings(activity))
            "getDeviceInfo" -> result.success(
                mapOf("packageName" to activity.packageName, "sdkInt" to Build.VERSION.SDK_INT),
            )
            "getInstallSource" -> result.success(InstallSource.read(activity))
            "takeLaunchRoute" -> {
                result.success(pendingRoute)
                pendingRoute = null
            }
            "requestAddTile" -> requestAddTile(call.argument("tile"), result)
            "openSystemPanel" -> result.success(openSystemPanel(call.argument("panel")))
            "getPrivateDns" -> background(result) {
                val state = PrivateDns.read(activity)
                mapOf("mode" to state.mode, "host" to state.hostname)
            }
            "setPrivateDns" -> result.success(setPrivateDns(call.argument("mode"), call.argument("host")).alsoRefresh())
            "grantWithRoot" -> grantWithRoot(result)
            "getDisplayState" -> background(result) {
                val scales = AnimationScale.read(activity)
                mapOf(
                    "grayscale" to Grayscale.isOn(activity),
                    "windowScale" to scales.window.toDouble(),
                    "transitionScale" to scales.transition.toDouble(),
                    "animatorScale" to scales.animator.toDouble(),
                    "fontScale" to FontScale.read(activity).toDouble(),
                )
            }
            "setGrayscale" -> result.success(Grayscale.set(activity, call.argument<Boolean>("on") == true).alsoRefresh())
            "setAnimationScale" -> {
                val scale = call.argument<Double>("scale")
                result.success((scale != null && AnimationScale.set(activity, scale.toFloat())).alsoRefresh())
            }
            "setFontScale" -> {
                val scale = call.argument<Double>("scale")
                result.success((scale != null && FontScale.set(activity, scale.toFloat())).alsoRefresh())
            }
            "getCaffeine" -> result.success(caffeineState())
            "startCaffeine" -> {
                Caffeine.start(activity, call.argument<Int>("minutes") ?: 0)
                result.success(caffeineState())
            }
            "stopCaffeine" -> {
                Caffeine.stop(activity)
                result.success(caffeineState())
            }
            "getBatteryInfo" -> background(result) {
                val battery = BatteryInfo.read(activity)
                mapOf(
                    "level" to battery.level,
                    "plugged" to battery.plugged,
                    "full" to battery.full,
                    "temperature" to battery.temperatureC?.toDouble(),
                    "watts" to battery.chargingWatts?.toDouble(),
                )
            }
            // Off the main thread: the address lookup scans networks and runs `getprop`
            // (~25 ms on a mid-range phone), which would delay the app's first frame.
            "getNetworkState" -> background(result) {
                mapOf(
                    "wirelessSupported" to WirelessDebugging.supported,
                    "wirelessDebugging" to WirelessDebugging.isOn(activity),
                    "devOptions" to WirelessDebugging.devOptionsEnabled(activity),
                    "address" to WirelessDebugging.address(activity),
                )
            }
            "setWirelessDebugging" -> result.success(
                WirelessDebugging.set(activity, call.argument<Boolean>("on") == true).alsoRefresh(),
            )
            "isAccessibilityServiceEnabled" -> result.success(SwitchlyAccessibilityService.isRunning())
            "openAccessibilitySettings" -> {
                SwitchlyAccessibilityService.openSettings(activity)
                result.success(null)
            }
            "takeScreenshot" -> result.success(SwitchlyAccessibilityService.takeScreenshot(delayMs = 200L))
            "getLaunchableApps" -> background(result) { LaunchableApps.load(activity) }
            "getActiveProfile" -> result.success(Profiles.activeId(activity))
            "applyProfile" -> {
                val profile = Profiles.all(activity).firstOrNull { it.id == call.argument<String>("id") }
                if (profile == null) {
                    result.success(false)
                } else {
                    background(result) { Profiles.apply(activity, profile).alsoRefresh() }
                }
            }
            "restoreProfile" -> background(result) { Profiles.restore(activity).alsoRefresh() }
            "refreshTiles" -> result.success(true.alsoRefresh())
            "openQrScanner" -> {
                activity.startActivity(Intent(activity, ScannerActivity::class.java))
                result.success(true)
            }
            "getAppVersion" -> {
                val pInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    activity.packageManager.getPackageInfo(activity.packageName, PackageManager.PackageInfoFlags.of(0))
                } else {
                    @Suppress("DEPRECATION")
                    activity.packageManager.getPackageInfo(activity.packageName, 0)
                }
                val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    pInfo.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    pInfo.versionCode.toLong()
                }
                result.success(mapOf("versionName" to (pInfo.versionName ?: "0.0.0"), "versionCode" to code))
            }
            "canInstallPackages" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    result.success(activity.packageManager.canRequestPackageInstalls())
                } else {
                    result.success(true)
                }
            }
            "openInstallPermissionSettings" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    try {
                        val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                            data = Uri.parse("package:${activity.packageName}")
                        }
                        activity.startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                } else {
                    result.success(false)
                }
            }
            "openUrl" -> {
                val url = call.argument<String>("url")
                if (url.isNullOrBlank()) {
                    result.success(false)
                } else {
                    try {
                        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        activity.startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
            }
            "openMailto" -> {
                val recipient = call.argument<String>("to")
                val subject = call.argument<String>("subject")
                val body = call.argument<String>("body")
                if (recipient.isNullOrBlank()) {
                    result.success(false)
                } else {
                    try {
                        val intent = Intent(Intent.ACTION_SENDTO).apply {
                            data = Uri.parse("mailto:")
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(recipient))
                            if (!subject.isNullOrBlank()) putExtra(Intent.EXTRA_SUBJECT, subject)
                            if (!body.isNullOrBlank()) putExtra(Intent.EXTRA_TEXT, body)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        activity.startActivity(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
            }
            "isInternetAvailable" -> {
                val cm = activity.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager
                val connected = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val network = cm?.activeNetwork
                    val caps = cm?.getNetworkCapabilities(network)
                    caps != null && caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET)
                } else {
                    @Suppress("DEPRECATION")
                    cm?.activeNetworkInfo?.isConnected == true
                }
                result.success(connected)
            }
            "installApk" -> {
                val path = call.argument<String>("path")
                if (path.isNullOrBlank()) {
                    result.error("invalid_path", "APK path cannot be null or empty", null)
                } else {
                    val file = File(path)
                    if (!file.exists()) {
                        result.error("file_not_found", "APK file does not exist at $path", null)
                    } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !activity.packageManager.canRequestPackageInstalls()) {
                        // Check Android 8.0+ unknown app install permission first
                        try {
                            val manageIntent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                                data = Uri.parse("package:${activity.packageName}")
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            activity.startActivity(manageIntent)
                        } catch (_: Exception) {}
                        result.error("permission_required", "Install permission required. Please enable it in Settings.", null)
                    } else {
                        try {
                            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.fileprovider", file)
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/vnd.android.package-archive")
                                clipData = ClipData.newRawUri("package", uri)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            }

                            // Explicitly grant URI permission to matching package installer components
                            val resolveInfos = activity.packageManager.queryIntentActivities(
                                intent,
                                PackageManager.MATCH_DEFAULT_ONLY
                            )
                            for (info in resolveInfos) {
                                activity.grantUriPermission(
                                    info.activityInfo.packageName,
                                    uri,
                                    Intent.FLAG_GRANT_READ_URI_PERMISSION
                                )
                            }
                            // Also explicitly grant to system package installer packages
                            for (installerPkg in listOf(
                                "com.google.android.packageinstaller",
                                "com.android.packageinstaller"
                            )) {
                                try {
                                    activity.grantUriPermission(installerPkg, uri, Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                } catch (_: Exception) {}
                            }

                            activity.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("install_failed", e.message, null)
                        }
                    }
                }
            }
            "hasUsageAccess" -> result.success(AppScreenTime.hasUsageAccess(activity))
            "openUsageAccessSettings" -> {
                AppScreenTime.openUsageAccessSettings(activity)
                result.success(true)
            }
            "getAppScreenTime" -> background(result) {
                val pkg = call.argument<String>("packageName") ?: ""
                val millis = AppScreenTime.getTodayForegroundTimeMillis(activity, pkg)
                mapOf(
                    "millis" to millis,
                    "formatted" to AppScreenTime.formatDuration(millis),
                )
            }
            "getTodayUsageStats" -> background(result) {
                AppScreenTime.getTodayAllUsageStats(activity)
            }
            "refreshAppScreenTimeTile" -> {
                TileRefresher.refresh(activity, AppScreenTimeTile::class.java)
                TileRefresher.refresh(activity, AppScreenTimeTile2::class.java)
                TileRefresher.refresh(activity, AppScreenTimeTile3::class.java)
                TileRefresher.refresh(activity, AppScreenTimeTile4::class.java)
                result.success(true)
            }
            "getPublicModeState" -> result.success(
                mapOf(
                    "active" to PublicMode.isActive(activity),
                    "endsAt" to PublicMode.endsAt(activity),
                    "hasUsageAccess" to PublicMode.hasUsageAccess(activity),
                    "canDrawOverlays" to PublicMode.canDrawOverlays(activity),
                    "hasDndAccess" to PublicMode.hasDndAccess(activity),
                    "isXiaomiDevice" to PublicMode.isXiaomiOrMiui(),
                    "hasMiuiPopupPermission" to PublicMode.hasMiuiBackgroundPopupPermission(activity),
                    "isIgnoringBattery" to PublicMode.isIgnoringBatteryOptimizations(activity),
                )
            )
            "activatePublicMode" -> background(result) {
                PublicMode.activate(activity).alsoRefresh()
            }
            "deactivatePublicMode" -> background(result) {
                PublicMode.deactivate(activity).alsoRefresh()
            }
            "canDrawOverlays" -> result.success(PublicMode.canDrawOverlays(activity))
            "openOverlayPermissionSettings" -> {
                PublicMode.openOverlaySettings(activity)
                result.success(true)
            }
            "hasDndAccess" -> result.success(PublicMode.hasDndAccess(activity))
            "openDndPermissionSettings" -> {
                PublicMode.openDndSettings(activity)
                result.success(true)
            }
            "openMiuiPermissions" -> {
                result.success(PublicMode.openMiuiPermissions(activity))
            }
            "openAutostartSettings" -> {
                result.success(PublicMode.openAutostartSettings(activity))
            }
            "isIgnoringBatteryOptimizations" -> {
                result.success(PublicMode.isIgnoringBatteryOptimizations(activity))
            }
            "requestIgnoreBatteryOptimizations" -> {
                result.success(PublicMode.requestIgnoreBatteryOptimizations(activity))
            }
            "isDeviceSecure" -> {
                val km = activity.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                val secure = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    km?.isDeviceSecure == true
                } else {
                    @Suppress("DEPRECATION")
                    km?.isKeyguardSecure == true
                }
                result.success(secure)
            }
            "authenticateDeviceOwner" -> {
                val km = activity.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                val isSecure = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    km?.isDeviceSecure == true
                } else {
                    @Suppress("DEPRECATION")
                    km?.isKeyguardSecure == true
                }

                if (km != null && isSecure) {
                    val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        @Suppress("DEPRECATION")
                        km.createConfirmDeviceCredentialIntent(
                            "Unlock Switchly Public Mode",
                            "Confirm device lock (fingerprint, face, PIN or pattern) to unlock"
                        )
                    } else null

                    if (intent != null) {
                        pendingDeviceAuth?.success(false)
                        pendingDeviceAuth = result
                        @Suppress("DEPRECATION")
                        activity.startActivityForResult(intent, REQUEST_DEVICE_CREDENTIAL)
                    } else {
                        result.success(false)
                    }
                } else {
                    // Device has no secure lock screen configured; cannot authenticate via device lock
                    result.success(false)
                }
            }
            "supportsPinWidget" -> {
                val supported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                    AppWidgetManager.getInstance(activity).isRequestPinAppWidgetSupported
                result.success(supported)
            }
            "requestPinWidget" -> {
                val widget = call.argument<String>("widget") ?: "nepali_date"
                val widgetClass = when (widget) {
                    "nepali_date_compact" -> NepaliDateCompactWidgetProvider::class.java
                    "payment_qr" -> PaymentQrWidgetProvider::class.java
                    "quick_actions" -> QuickActionsWidgetProvider::class.java
                    "volume" -> VolumeWidgetProvider::class.java
                    "volume_compact" -> VolumeCompactWidgetProvider::class.java
                    else -> NepaliDateWidgetProvider::class.java
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    val appWidgetManager = AppWidgetManager.getInstance(activity)
                    if (appWidgetManager.isRequestPinAppWidgetSupported) {
                        val component = ComponentName(activity, widgetClass)
                        val success = try {
                            appWidgetManager.requestPinAppWidget(component, null, null)
                        } catch (e: Exception) {
                            false
                        }
                        result.success(if (success) "pinned" else "not_supported")
                        return
                    }
                }
                result.success("not_supported")
            }
            "refreshWidgets" -> {
                WidgetRefresher.refreshAll(activity)
                result.success(true)
            }
            "getVolumeLevels" -> {
                result.success(VolumeController.getAllLevels(activity))
            }
            "setVolumeLevel" -> {
                val stream = call.argument<String>("stream") ?: "music"
                val level = call.argument<Int>("level") ?: 0
                val playSound = call.argument<Boolean>("playSound") == true
                val showUi = call.argument<Boolean>("showUi") == true
                var flags = 0
                if (playSound) flags = flags or android.media.AudioManager.FLAG_PLAY_SOUND
                if (showUi) flags = flags or android.media.AudioManager.FLAG_SHOW_UI
                val success = VolumeController.setStreamVolume(
                    activity,
                    VolumeController.streamTypeFromString(stream),
                    level,
                    flags
                )
                WidgetRefresher.refreshVolume(activity)
                TileRefresher.refresh(activity, VolumeTile::class.java)
                result.success(success)
            }
            "adjustVolume" -> {
                val stream = call.argument<String>("stream") ?: "music"
                val directionStr = call.argument<String>("direction") ?: "up"
                val increase = directionStr.lowercase() == "up"
                val info = VolumeController.adjustVolumeStep(
                    activity,
                    VolumeController.streamTypeFromString(stream),
                    increase,
                    android.media.AudioManager.FLAG_SHOW_UI
                )
                WidgetRefresher.refreshVolume(activity)
                TileRefresher.refresh(activity, VolumeTile::class.java)
                result.success(info.percent)
            }
            "setRingerMode" -> {
                val mode = call.argument<Int>("mode") ?: android.media.AudioManager.RINGER_MODE_NORMAL
                val success = VolumeController.setRingerMode(activity, mode)
                WidgetRefresher.refreshVolume(activity)
                TileRefresher.refresh(activity, VolumeTile::class.java)
                result.success(success)
            }
            "showSystemVolume" -> {
                result.success(VolumeController.showSystemVolume(activity))
            }
            "openSoundSettings" -> {
                val intent = Intent(Settings.ACTION_SOUND_SETTINGS).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                }
                try {
                    activity.startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.success(false)
                }
            }
            "syncReminders" -> background(result) {
                ReminderScheduler.syncAll(activity)
                true
            }
            "getReminderPermissions" -> result.success(
                mapOf(
                    "notificationsAllowed" to ReminderNotifier.areNotificationsAllowed(activity),
                    "canScheduleExactAlarms" to ReminderScheduler.canScheduleExactAlarms(activity),
                    "isIgnoringBattery" to PublicMode.isIgnoringBatteryOptimizations(activity),
                    "sdkInt" to Build.VERSION.SDK_INT,
                ),
            )
            "requestNotificationPermission" -> requestNotificationPermission(result)
            "openNotificationSettings" -> result.success(openNotificationSettings())
            "openExactAlarmSettings" -> result.success(openExactAlarmSettings())
            "sendTestReminderNotification" -> result.success(ReminderNotifier.showTest(activity))
            "hasNotificationVaultAccess" -> result.success(NotificationVault.hasAccess(activity))
            "openNotificationVaultSettings" -> result.success(NotificationVault.openAccessSettings(activity))
            "getNotificationVaultSnapshot" -> background(result) {
                val db = NotificationVaultDb.get(activity)
                val config = NotificationVault.getConfig(activity)
                db.pruneExpired(config.retentionDays)
                val queryResult = db.query(
                    searchQuery = call.argument("query"),
                    packageName = call.argument("packageName"),
                    otpOnly = call.argument<Boolean>("otpOnly") == true,
                    limit = call.argument<Int>("limit") ?: 150,
                    offset = call.argument<Int>("offset") ?: 0,
                )
                mapOf(
                    "hasAccess" to NotificationVault.hasAccess(activity),
                    "config" to config.toMap(),
                    "totalCount" to queryResult.totalCount,
                    "otpCount" to queryResult.otpCount,
                    "entries" to queryResult.entries.map { it.toMap() },
                    "apps" to db.distinctApps().map { it.toMap() },
                )
            }
            "deleteNotificationVaultEntry" -> background(result) {
                val id = (call.argument<Number>("id") ?: -1L).toLong()
                val deleted = NotificationVaultDb.get(activity).deleteById(id)
                if (deleted) NotificationVault.notifyChanged(activity)
                deleted
            }
            "clearNotificationVault" -> background(result) {
                NotificationVaultDb.get(activity).clearAll()
                NotificationVault.notifyChanged(activity)
                true
            }
            "saveNotificationVaultConfig" -> background(result) {
                val enabled = call.argument<Boolean>("enabled") ?: true
                val retentionDays = (call.argument<Number>("retentionDays") ?: 7).toInt().coerceIn(1, 30)
                val excluded = call.argument<List<String>>("excludedPackages")?.toSet() ?: emptySet()
                NotificationVault.saveConfig(
                    activity,
                    VaultConfig(
                        enabled = enabled,
                        retentionDays = retentionDays,
                        excludedPackages = excluded,
                    ),
                )
                true
            }
            "getDataPackState" -> background(result) {
                val now = System.currentTimeMillis()
                val hasAccess = DataPack.hasUsageAccess(activity)
                val config = DataPack.config(activity)
                val status = if (hasAccess) DataPack.status(activity, now) else null
                mapOf(
                    "hasUsageAccess" to hasAccess,
                    "configured" to (config != null),
                    "status" to status?.let(DataPack::statusMap),
                    "measuredBytes" to if (status != null) DataPack.measuredThisCycle(activity, now) else 0L,
                    "now" to now,
                )
            }
            "getDataPackApps" -> background(result) {
                val now = System.currentTimeMillis()
                val config = DataPack.config(activity)
                if (config == null || !DataPack.hasUsageAccess(activity)) {
                    emptyList<Map<String, Any?>>()
                } else {
                    val start = DataPackMath.cycleStart(config, now)
                    val end = minOf(now, DataPackMath.expiresAt(config, now))
                    MobileDataUsage.byApp(activity, start, end).map {
                        mapOf(
                            "package" to it.packageName,
                            "label" to it.label,
                            "bytes" to it.bytes,
                            "icon" to it.icon,
                        )
                    }
                }
            }
            "syncDataPack" -> background(result) {
                DataPackAlerts.sync(activity)
                DataPack.refreshTiles(activity)
                true
            }
            "getBalanceState" -> background(result) {
                mapOf(
                    "hasCallPermission" to DataPack.hasCallPermission(activity),
                    "code" to DataPack.balanceCode(activity),
                    "checking" to DataPack.isChecking,
                    "carrier" to DataPack.carrierInfo(activity),
                    "last" to DataPack.lastBalance(activity)?.toMap(),
                    "lastGood" to DataPack.lastGoodBalance(activity)?.toMap(),
                )
            }
            "checkBalance" -> DataPack.checkBalance(activity, call.argument<String>("code")) {
                result.success(it.toMap())
            }
            "requestCallPermission" -> requestCallPermission(result)
            "exportBackup" -> launchBackupExport(result)
            "importBackup" -> launchBackupImport(result)
            else -> result.notImplemented()
        }
    }

    /** `endsAt` is epoch millis, or 0 when there is no time limit. */
    private fun caffeineState() = mapOf("on" to Caffeine.isOn, "minutes" to Caffeine.minutes, "endsAt" to Caffeine.endsAt)

    /** Tiles are active tiles, so any state change must be pushed to them. */
    private fun <T> T.alsoRefresh(): T = also { TileRefresher.refreshAll(activity) }

    /** Runs [work] off the main thread and replies on it. */
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        thread(name = "qs-channel") {
            val value = try {
                work()
            } catch (e: Exception) {
                mainHandler.post { result.error("failed", e.message, null) }
                return@thread
            }
            mainHandler.post { result.success(value) }
        }
    }

    private var pendingDeviceAuth: MethodChannel.Result? = null
    private var pendingNotificationPermission: MethodChannel.Result? = null
    private var pendingCallPermission: MethodChannel.Result? = null
    private var pendingBackupExport: MethodChannel.Result? = null
    private var pendingBackupImport: MethodChannel.Result? = null

    /** Forwarded from MainActivity. Returns true if the result was ours. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent? = null): Boolean {
        if (requestCode == REQUEST_DEVICE_CREDENTIAL) {
            val res = pendingDeviceAuth ?: return true
            pendingDeviceAuth = null
            res.success(resultCode == Activity.RESULT_OK)
            return true
        }
        if (requestCode == REQUEST_EXPORT_BACKUP) {
            val res = pendingBackupExport ?: return true
            pendingBackupExport = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri == null) {
                res.success(mapOf("status" to "cancelled"))
            } else {
                background(res) { BackupManager.exportToUri(activity, uri) }
            }
            return true
        }
        if (requestCode == REQUEST_IMPORT_BACKUP) {
            val res = pendingBackupImport ?: return true
            pendingBackupImport = null
            val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
            if (uri == null) {
                res.success(mapOf("status" to "cancelled"))
            } else {
                background(res) { BackupManager.importFromUri(activity, uri) }
            }
            return true
        }
        return false
    }

    private fun launchBackupExport(result: MethodChannel.Result) {
        if (pendingBackupExport != null || pendingBackupImport != null) {
            result.error("busy", "A backup operation is already in progress.", null)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/octet-stream"
            putExtra(Intent.EXTRA_TITLE, BackupManager.defaultBackupFilename())
        }
        try {
            pendingBackupExport = result
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_EXPORT_BACKUP)
        } catch (e: Exception) {
            pendingBackupExport = null
            result.error("picker_unavailable", e.message ?: "Could not open file saver.", null)
        }
    }

    private fun launchBackupImport(result: MethodChannel.Result) {
        if (pendingBackupExport != null || pendingBackupImport != null) {
            result.error("busy", "A backup operation is already in progress.", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
        }
        try {
            pendingBackupImport = result
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, REQUEST_IMPORT_BACKUP)
        } catch (e: Exception) {
            pendingBackupImport = null
            result.error("picker_unavailable", e.message ?: "Could not open file picker.", null)
        }
    }

    /** Forwarded from MainActivity for runtime permission prompts. */
    fun onRequestPermissionsResult(requestCode: Int, grantResults: IntArray): Boolean {
        if (requestCode == REQUEST_POST_NOTIFICATIONS) {
            val res = pendingNotificationPermission ?: return true
            pendingNotificationPermission = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            res.success(granted && ReminderNotifier.areNotificationsAllowed(activity))
            return true
        }
        if (requestCode == REQUEST_CALL_PHONE) {
            val res = pendingCallPermission ?: return true
            pendingCallPermission = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (granted) DataPack.refreshTiles(activity)
            res.success(granted)
            return true
        }
        return false
    }

    /**
     * Asks for CALL_PHONE (needed to send USSD codes). If the user chose "Don't ask again",
     * Android won't show the prompt, so open the app's settings page instead.
     */
    private fun requestCallPermission(result: MethodChannel.Result) {
        if (DataPack.hasCallPermission(activity)) {
            result.success(true)
            return
        }
        val state = SharedConfig.nativeState(activity)
        val askedBefore = state.getBoolean(KEY_ASKED_CALL_PERM, false)
        if (askedBefore && !activity.shouldShowRequestPermissionRationale(Manifest.permission.CALL_PHONE)) {
            try {
                activity.startActivity(
                    Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${activity.packageName}")),
                )
            } catch (_: ActivityNotFoundException) {
            }
            result.success(false)
            return
        }
        state.edit().putBoolean(KEY_ASKED_CALL_PERM, true).apply()
        pendingCallPermission?.success(false)
        pendingCallPermission = result
        activity.requestPermissions(arrayOf(Manifest.permission.CALL_PHONE), REQUEST_CALL_PHONE)
    }

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (ReminderNotifier.areNotificationsAllowed(activity)) {
            result.success(true)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            openNotificationSettings()
            result.success(false)
            return
        }
        val state = SharedConfig.nativeState(activity)
        val hasRuntimePerm = activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        if (hasRuntimePerm) {
            // Runtime permission granted, but channel/app notifications disabled in system settings.
            openNotificationSettings()
            result.success(false)
            return
        }
        val askedBefore = state.getBoolean(KEY_ASKED_NOTIF_PERM, false)
        val shouldShowRationale = activity.shouldShowRequestPermissionRationale(Manifest.permission.POST_NOTIFICATIONS)
        if (askedBefore && !shouldShowRationale) {
            openNotificationSettings()
            result.success(false)
            return
        }
        state.edit().putBoolean(KEY_ASKED_NOTIF_PERM, true).apply()
        pendingNotificationPermission?.success(false)
        pendingNotificationPermission = result
        activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_POST_NOTIFICATIONS)
    }

    private fun openNotificationSettings(): Boolean {
        val intents = listOf(
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
            },
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", activity.packageName, null)
            },
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }
        return false
    }

    private fun openExactAlarmSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val intents = listOf(
            Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:${activity.packageName}")
            },
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", activity.packageName, null)
            },
        )
        for (intent in intents) {
            try {
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                activity.startActivity(intent)
                return true
            } catch (_: Exception) {}
        }
        return false
    }

    private fun setPrivateDns(mode: String?, host: String?): Boolean = when (mode) {
        PrivateDns.MODE_OFF, PrivateDns.MODE_AUTOMATIC -> PrivateDns.setMode(activity, mode)
        PrivateDns.MODE_HOSTNAME -> !host.isNullOrBlank() && PrivateDns.setHostname(activity, host)
        else -> false
    }

    /**
     * Grants WRITE_SECURE_SETTINGS to ourselves via `su`. Runs off the main thread because
     * the root manager shows a prompt and `waitFor()` blocks until the user answers.
     */
    private fun grantWithRoot(result: MethodChannel.Result) {
        val command = "pm grant ${activity.packageName} ${Manifest.permission.WRITE_SECURE_SETTINGS}"
        thread(name = "root-grant") {
            val granted = try {
                Runtime.getRuntime().exec(arrayOf("su", "-c", command)).waitFor() == 0
            } catch (e: IOException) {
                false // No su binary: not rooted.
            } catch (e: InterruptedException) {
                false
            }
            mainHandler.post { result.success(granted && Permissions.hasWriteSecureSettings(activity)) }
        }
    }

    private fun requestAddTile(tileId: String?, result: MethodChannel.Result) {
        val tile = TileRegistry.byId(tileId)
            ?: return result.error("unknown_tile", "No tile with id $tileId", null)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return result.success("unsupported")
        }
        requestAddTileApi33(ComponentName(activity, tile.service), tile.label, tile.icon, result)
    }

    @RequiresApi(Build.VERSION_CODES.TIRAMISU)
    private fun requestAddTileApi33(component: ComponentName, label: Int, icon: Int, result: MethodChannel.Result) {
        val statusBar = activity.getSystemService(StatusBarManager::class.java)
        statusBar.requestAddTileService(
            component,
            activity.getString(label),
            Icon.createWithResource(activity, icon),
            activity.mainExecutor,
        ) { code ->
            result.success(
                when (code) {
                    StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ADDED -> "added"
                    StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_ALREADY_ADDED -> "already_added"
                    StatusBarManager.TILE_ADD_REQUEST_RESULT_TILE_NOT_ADDED -> "not_added"
                    else -> "error" // Negative TILE_ADD_REQUEST_ERROR_* codes.
                },
            )
        }
    }

    private fun openSystemPanel(panel: String?): Boolean {
        val action = when (panel) {
            "internet" -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                Settings.Panel.ACTION_INTERNET_CONNECTIVITY
            } else {
                Settings.ACTION_WIFI_SETTINGS
            }
            "developer_options" -> Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS
            else -> return false
        }
        return try {
            activity.startActivity(Intent(action))
            true
        } catch (e: ActivityNotFoundException) {
            try {
                if (panel == "internet") {
                    activity.startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                    return true
                }
            } catch (_: Exception) {}
            false
        }
    }

    companion object {
        const val NAME = "qs_toggles"
        private const val REQUEST_DEVICE_CREDENTIAL = 4712
        private const val REQUEST_POST_NOTIFICATIONS = 4713
        private const val REQUEST_EXPORT_BACKUP = 4714
        private const val REQUEST_IMPORT_BACKUP = 4715
        private const val REQUEST_CALL_PHONE = 4716
        private const val KEY_ASKED_CALL_PERM = "asked_call_phone_permission"
        private const val KEY_ASKED_NOTIF_PERM = "asked_post_notifications"
    }
}
