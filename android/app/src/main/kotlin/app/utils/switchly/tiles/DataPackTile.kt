package app.utils.switchly.tiles

import android.service.quicksettings.Tile
import app.utils.switchly.LaunchRoutes
import app.utils.switchly.datapack.DataPack
import app.utils.switchly.datapack.DataPackMath
import app.utils.switchly.screentime.AppScreenTime
import app.utils.switchly.tiles.base.BaseTile

/**
 * Data left in the user's mobile data pack, e.g. "1.2 GB left" / "3 days · 62% used".
 *
 * Not an active tile: it re-reads usage every time the panel opens, so the number is always
 * current without any background polling.
 */
class DataPackTile : BaseTile() {
    override val requiresSecureSettings = false
    override val requiresUnlock = false

    override fun render(tile: Tile) {
        if (!DataPack.hasUsageAccess(this)) {
            tile.state = Tile.STATE_INACTIVE
            tile.subtitle = "Permission needed"
            return
        }
        val status = DataPack.status(this)
        if (status == null) {
            tile.state = Tile.STATE_INACTIVE
            tile.subtitle = "Tap to set up"
            return
        }
        when {
            status.expired -> {
                tile.state = Tile.STATE_INACTIVE
                tile.subtitle = "Expired"
            }
            status.usedUp -> {
                tile.state = Tile.STATE_INACTIVE
                tile.label = "Data used up"
                tile.subtitle = "${status.daysLeft}d left on pack"
            }
            else -> {
                tile.state = Tile.STATE_ACTIVE
                tile.label = "${DataPackMath.formatBytes(status.remainingBytes)} left"
                tile.subtitle = "${status.daysLeft}d · ${status.percentUsed}% used"
            }
        }
    }

    override fun onTap() {
        if (!DataPack.hasUsageAccess(this)) {
            AppScreenTime.openUsageAccessSettings(this)
            return
        }
        launchApp(LaunchRoutes.tile("data_pack"))
    }
}
