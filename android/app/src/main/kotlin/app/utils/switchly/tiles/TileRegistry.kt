package app.utils.switchly.tiles

import android.content.ComponentName
import android.service.quicksettings.TileService
import androidx.annotation.DrawableRes
import androidx.annotation.StringRes
import app.utils.switchly.R

/** A tile's stable id (shared with Flutter's tile catalog) and its manifest-facing resources. */
data class TileInfo(
    val id: String,
    val service: Class<out TileService>,
    @StringRes val label: Int,
    @DrawableRes val icon: Int,
)

/** Every tile the app ships. Ids must match lib/core/tiles/tile_catalog.dart. */
object TileRegistry {
    val all = listOf(
        TileInfo("private_dns", PrivateDnsTile::class.java, R.string.tile_private_dns, R.drawable.ic_tile_dns),
        TileInfo("grayscale", GrayscaleTile::class.java, R.string.tile_grayscale, R.drawable.ic_tile_grayscale),
        TileInfo("animation_speed", AnimationSpeedTile::class.java, R.string.tile_animation_speed, R.drawable.ic_tile_speed),
        TileInfo("wireless_debugging", WirelessDebuggingTile::class.java, R.string.tile_wireless_debugging, R.drawable.ic_tile_adb),
        TileInfo("screenshot", ScreenshotTile::class.java, R.string.tile_screenshot, R.drawable.ic_tile_screenshot),
        TileInfo("profiles", ProfileTile::class.java, R.string.tile_profiles, R.drawable.ic_tile_profiles),
        TileInfo("quick_texts", QuickTextsTile::class.java, R.string.tile_quick_texts, R.drawable.ic_tile_texts),
        TileInfo("bs_date", BsDateTile::class.java, R.string.tile_bs_date, R.drawable.ic_tile_calendar),
        TileInfo("payment_qr", PaymentQrTile::class.java, R.string.tile_payment_qr, R.drawable.ic_tile_qr),
        TileInfo("battery", BatteryTile::class.java, R.string.tile_battery, R.drawable.ic_tile_battery),
        TileInfo("font_size", FontSizeTile::class.java, R.string.tile_font_size, R.drawable.ic_tile_font),
        TileInfo("caffeine", CaffeineTile::class.java, R.string.tile_caffeine, R.drawable.ic_tile_coffee),
        TileInfo("qr_scanner", QrScannerTile::class.java, R.string.tile_qr_scanner, R.drawable.ic_tile_scan),
        TileInfo("app_screen_time", AppScreenTimeTile::class.java, R.string.tile_app_screen_time_1, R.drawable.ic_tile_timer),
        TileInfo("app_screen_time_1", AppScreenTimeTile::class.java, R.string.tile_app_screen_time_1, R.drawable.ic_tile_timer),
        TileInfo("app_screen_time_2", AppScreenTimeTile2::class.java, R.string.tile_app_screen_time_2, R.drawable.ic_tile_timer),
        TileInfo("app_screen_time_3", AppScreenTimeTile3::class.java, R.string.tile_app_screen_time_3, R.drawable.ic_tile_timer),
        TileInfo("app_screen_time_4", AppScreenTimeTile4::class.java, R.string.tile_app_screen_time_4, R.drawable.ic_tile_timer),
        TileInfo("public_mode", PublicModeTile::class.java, R.string.tile_public_mode, R.drawable.ic_tile_public_mode),
        TileInfo("volume", VolumeTile::class.java, R.string.tile_volume, R.drawable.ic_tile_volume),
        TileInfo("reminders", ReminderTile::class.java, R.string.tile_reminders, R.drawable.ic_tile_reminder),
        TileInfo(
            "notification_vault",
            NotificationVaultTile::class.java,
            R.string.tile_notification_vault,
            R.drawable.ic_tile_notification_vault,
        ),
        TileInfo("data_pack", DataPackTile::class.java, R.string.tile_data_pack, R.drawable.ic_tile_data),
        TileInfo("balance_check", BalanceTile::class.java, R.string.tile_balance_check, R.drawable.ic_tile_balance),
    )

    fun byId(id: String?): TileInfo? {
        if (id == "app_screen_time") return all.firstOrNull { it.id == "app_screen_time_1" }
        return all.firstOrNull { it.id == id }
    }

    fun byComponent(component: ComponentName?): TileInfo? =
        all.firstOrNull { it.service.name == component?.className }
}
