package app.utils.switchly.tiles

import android.content.Intent
import android.service.quicksettings.Tile
import app.utils.switchly.LaunchRoutes
import app.utils.switchly.notifications.NotificationVault
import app.utils.switchly.notifications.NotificationVaultActivity
import app.utils.switchly.notifications.NotificationVaultDb
import app.utils.switchly.tiles.base.BaseTile

/** Shows Notification Vault capture status and opens recent dismissed notifications/OTPs. */
class NotificationVaultTile : BaseTile() {
    override val requiresSecureSettings = false
    override val requiresUnlock = true

    override fun render(tile: Tile) {
        if (!NotificationVault.hasAccess(this)) {
            tile.state = Tile.STATE_INACTIVE
            tile.subtitle = "Access needed"
            return
        }
        val config = NotificationVault.getConfig(this)
        val count = NotificationVaultDb.get(this).totalCount()
        tile.state = if (config.enabled) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.subtitle = when {
            !config.enabled -> "Paused · $count saved"
            count == 0 -> "Listening"
            count == 1 -> "1 saved"
            else -> "$count saved"
        }
    }

    override fun onTap() {
        if (!NotificationVault.hasAccess(this)) {
            launchApp(LaunchRoutes.tile("notification_vault"))
            return
        }
        startActivityAndCollapseCompat(Intent(this, NotificationVaultActivity::class.java))
    }
}
