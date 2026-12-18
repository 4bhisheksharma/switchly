package app.utils.switchly.tiles

import android.service.quicksettings.Tile
import android.text.format.DateUtils
import app.utils.switchly.LaunchRoutes
import app.utils.switchly.datapack.DataPack
import app.utils.switchly.datapack.UssdParser
import app.utils.switchly.tiles.base.BaseTile

/**
 * Checks the SIM balance with one tap by sending the operator's USSD code (e.g. *400#) in the
 * background, then shows the reply on the tile: "Rs 45.20 · 1.5 GB" / "5 min ago".
 *
 * Not an active tile, so the "ago" text is fresh whenever the panel opens.
 */
class BalanceTile : BaseTile() {
    override val requiresSecureSettings = false

    // The tile only sends the user's own saved code, so it's fine from the lock screen.
    override val requiresUnlock = false

    override fun render(tile: Tile) {
        if (!DataPack.hasCallPermission(this) || !UssdParser.isValidCode(DataPack.balanceCode(this))) {
            tile.state = Tile.STATE_INACTIVE
            tile.subtitle = "Tap to set up"
            return
        }
        if (DataPack.isChecking) {
            tile.state = Tile.STATE_ACTIVE
            tile.subtitle = "Checking…"
            return
        }
        val last = DataPack.lastBalance(this)
        tile.state = Tile.STATE_INACTIVE
        when {
            last == null -> tile.subtitle = "Tap to check"
            !last.ok -> {
                DataPack.lastGoodBalance(this)?.parsed?.summary?.let { tile.label = it }
                tile.subtitle = "Failed · tap to retry"
            }
            else -> {
                last.parsed.summary?.let { tile.label = it }
                val now = System.currentTimeMillis()
                tile.subtitle = if (now - last.checkedAt < DateUtils.MINUTE_IN_MILLIS) {
                    "Just now"
                } else {
                    DateUtils.getRelativeTimeSpanString(
                        last.checkedAt,
                        now,
                        DateUtils.MINUTE_IN_MILLIS,
                        DateUtils.FORMAT_ABBREV_RELATIVE,
                    ).toString()
                }
            }
        }
    }

    override fun onTap() {
        if (!DataPack.hasCallPermission(this) || !UssdParser.isValidCode(DataPack.balanceCode(this))) {
            launchApp(LaunchRoutes.tile("balance_check"))
            return
        }
        if (DataPack.isChecking) return
        DataPack.checkBalance(this) { refresh() }
        refresh()
    }
}
