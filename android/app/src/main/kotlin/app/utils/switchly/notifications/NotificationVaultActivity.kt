package app.utils.switchly.notifications

import android.app.Activity
import android.app.AlertDialog
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.text.format.DateUtils
import android.view.ContextThemeWrapper
import android.view.LayoutInflater
import android.view.View
import android.view.ViewGroup
import android.widget.ArrayAdapter
import android.widget.TextView
import android.widget.Toast
import app.utils.switchly.LaunchRoutes
import app.utils.switchly.MainActivity
import app.utils.switchly.R
import app.utils.switchly.publicmode.PublicMode

/**
 * Fast dialog activity opened from the Notification Vault Quick Settings tile.
 * Lists recent dismissed notifications for one-tap OTP or text recovery.
 */
class NotificationVaultActivity : Activity() {
    private var dialog: AlertDialog? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (PublicMode.finishIfHidden(this, "notification_vault")) return
        // Protect private dismissed notifications/OTPs behind device unlock.
        setShowWhenLocked(false)

        val entries = NotificationVaultDb.get(this).query(limit = 10).entries
        val themed = ContextThemeWrapper(this, android.R.style.Theme_DeviceDefault_DayNight)
        val builder = AlertDialog.Builder(themed)
            .setTitle(getString(R.string.tile_notification_vault))
            .setNeutralButton("Search vault") { _, _ ->
                openVaultScreen()
            }
            .setNegativeButton("Close") { _, _ ->
                finish()
            }
            .setOnCancelListener {
                finish()
            }

        if (!NotificationVault.hasAccess(this)) {
            builder.setMessage("Enable Notification Access so Switchly can capture dismissed alerts and OTPs offline.")
                .setPositiveButton("Grant access") { _, _ ->
                    NotificationVault.openAccessSettings(this)
                    finish()
                }
        } else if (entries.isEmpty()) {
            builder.setMessage("No dismissed notifications saved yet. Swiped or cleared alerts appear here offline.")
        } else {
            builder.setAdapter(adapter(themed, entries)) { _, which ->
                copyEntry(entries[which])
                finish()
            }
        }

        dialog = builder.create().apply {
            setOnDismissListener { finish() }
            show()
        }
    }

    private fun openVaultScreen() {
        val intent = Intent(this, MainActivity::class.java).apply {
            putExtra(LaunchRoutes.EXTRA_ROUTE, LaunchRoutes.tile("notification_vault"))
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(intent)
        finish()
    }

    private fun adapter(context: Context, items: List<VaultEntry>) =
        object : ArrayAdapter<VaultEntry>(context, R.layout.item_quick_text, items) {
            private val inflater = LayoutInflater.from(context)

            override fun getView(position: Int, convertView: View?, parent: ViewGroup): View {
                val view = convertView ?: inflater.inflate(R.layout.item_quick_text, parent, false)
                val item = items[position]
                val ago = DateUtils.getRelativeTimeSpanString(
                    item.dismissedAtMillis,
                    System.currentTimeMillis(),
                    DateUtils.MINUTE_IN_MILLIS,
                    DateUtils.FORMAT_ABBREV_RELATIVE,
                )
                val otpTag = item.otpCode?.let { "[OTP $it] " }.orEmpty()
                val header = "$otpTag${item.appName} · $ago"
                val snippet = listOf(item.title, item.body)
                    .filter { it.isNotBlank() }
                    .joinToString(": ")
                    .ifBlank { NotificationVault.reasonLabel(item.removalReason) }

                view.findViewById<TextView>(R.id.title).text = header
                view.findViewById<TextView>(R.id.preview).text = snippet
                return view
            }
        }

    private fun copyEntry(item: VaultEntry) {
        val copyText = item.otpCode ?: listOf(item.title, item.body).filter { it.isNotBlank() }.joinToString("\n")
        val label = if (item.otpCode != null) "OTP ${item.otpCode}" else item.appName
        if (copyText.isBlank()) return

        val clip = ClipData.newPlainText(label, copyText)
        val cm = getSystemService(ClipboardManager::class.java)
        cm?.setPrimaryClip(clip)

        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            val feedback = if (item.otpCode != null) "Copied OTP ${item.otpCode}" else "Copied ${item.appName} alert"
            Toast.makeText(this, feedback, Toast.LENGTH_SHORT).show()
        }
    }

    override fun onDestroy() {
        dialog?.dismiss()
        dialog = null
        super.onDestroy()
    }
}
