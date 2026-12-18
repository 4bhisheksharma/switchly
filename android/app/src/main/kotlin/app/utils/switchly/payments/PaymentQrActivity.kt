package app.utils.switchly.payments

import android.app.Activity
import android.graphics.Color
import android.graphics.drawable.ColorDrawable
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import app.utils.switchly.publicmode.PublicMode

/**
 * Full-screen payment QR at maximum brightness, opened by the Payment QR tile.
 *
 * A plain (non-Flutter) activity so it opens quickly, and an activity rather than a tile dialog
 * because TileService.showDialog only works while SystemUI is listening to the tile, which
 * some launchers (notably MIUI's Control Center) don't guarantee: the dialog would silently not
 * appear. Shown over the lock screen: a receive-only QR can't be used to take money.
 */
class PaymentQrActivity : Activity() {
    private var isFullBrightness = true
    private var qrView: QrView? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (PublicMode.finishIfHidden(this, "payment_qr")) return
        val qrs = PaymentQrs.all(this)
        if (qrs.isEmpty()) {
            finish()
            return
        }
        setShowWhenLocked(true)
        window.apply {
            setBackgroundDrawable(ColorDrawable(Color.rgb(8, 8, 12)))
            addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                attributes = attributes.apply {
                    layoutInDisplayCutoutMode =
                        WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
            }
        }

        isFullBrightness = PaymentQrs.isMaxBrightnessEnabled(this)
        applyBrightness(isFullBrightness)

        qrView = QrView(
            context = this,
            qrs = qrs,
            initialFullBrightness = isFullBrightness,
            onToggleBrightness = { full ->
                applyBrightness(full)
                PaymentQrs.setMaxBrightnessEnabled(this, full)
            },
            onClose = ::finish,
        ).also { setContentView(it.root) }
    }

    override fun onDestroy() {
        qrView?.dispose()
        qrView = null
        super.onDestroy()
    }

    private fun applyBrightness(full: Boolean) {
        isFullBrightness = full
        window.attributes = window.attributes.apply {
            screenBrightness = if (full) {
                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_FULL
            } else {
                WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
            }
        }
    }
}
