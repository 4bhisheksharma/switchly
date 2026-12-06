package app.utils.switchly.notifications

import android.app.Notification
import android.app.Person
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Parcelable
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

/**
 * Listens for dismissed notifications locally and archives non-ongoing alerts (including OTPs)
 * into [NotificationVaultDb]. Runs 100% offline with zero network usage.
 */
class NotificationVaultService : NotificationListenerService() {

    private data class PayloadSnapshot(
        val packageName: String,
        val title: String,
        val body: String,
        val channelName: String?,
        val postedAtMillis: Long,
    )

    private val ioExecutor = Executors.newSingleThreadExecutor { r ->
        Thread(r, "notif-vault-db").apply { isDaemon = true }
    }
    private val appNameCache = ConcurrentHashMap<String, String>()
    private val activeSnapshots = Collections.synchronizedMap(
        object : LinkedHashMap<String, PayloadSnapshot>(64, 0.75f, true) {
            override fun removeEldestEntry(eldest: MutableMap.MutableEntry<String, PayloadSnapshot>?): Boolean =
                size > MAX_CACHED_SNAPSHOTS
        },
    )

    override fun onListenerConnected() {
        super.onListenerConnected()
        ioExecutor.execute {
            runCatching {
                val active = activeNotifications ?: return@runCatching
                for (sbn in active) {
                    cacheSnapshotIfEligible(sbn, currentRanking)
                }
            }
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?, rankingMap: RankingMap?) {
        cacheSnapshotIfEligible(sbn, rankingMap)
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        cacheSnapshotIfEligible(sbn, currentRanking)
    }

    override fun onNotificationRemoved(
        sbn: StatusBarNotification?,
        rankingMap: RankingMap?,
        reason: Int,
    ) {
        archiveRemoved(sbn, rankingMap, reason)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        archiveRemoved(sbn, currentRanking, REASON_CANCEL)
    }

    override fun onDestroy() {
        activeSnapshots.clear()
        ioExecutor.shutdown()
        super.onDestroy()
    }

    private fun cacheSnapshotIfEligible(sbn: StatusBarNotification?, rankingMap: RankingMap?) {
        if (sbn == null) return
        val config = NotificationVault.getConfig(this)
        if (!config.enabled || sbn.packageName in config.excludedPackages) return
        val payload = extractPayload(sbn, rankingMap) ?: return
        activeSnapshots[sbn.key] = payload
    }

    private fun archiveRemoved(sbn: StatusBarNotification?, rankingMap: RankingMap?, reason: Int) {
        if (sbn == null) return
        val cached = activeSnapshots.remove(sbn.key)
        val config = NotificationVault.getConfig(this)
        if (!config.enabled || sbn.packageName in config.excludedPackages) return

        // Skip internal listener/group cancellation churn; focus on dismissed, tapped, cleared, or timed-out items.
        if (reason == REASON_LISTENER_CANCEL ||
            reason == REASON_LISTENER_CANCEL_ALL ||
            reason == REASON_GROUP_SUMMARY_CANCELED ||
            reason == REASON_GROUP_OPTIMIZATION
        ) {
            return
        }

        val current = extractPayload(sbn, rankingMap)
        val chosen = pickRicherPayload(current, cached) ?: return
        val dismissedAt = System.currentTimeMillis()
        val reasonKey = mapReason(reason)
        val retentionDays = config.retentionDays

        ioExecutor.execute {
            val appName = resolveAppName(chosen.packageName)
            val otp = NotificationVault.extractOtp(chosen.title, chosen.body)
            val rowId = NotificationVaultDb.get(this).insert(
                packageName = chosen.packageName,
                appName = appName,
                title = chosen.title,
                body = chosen.body,
                channelName = chosen.channelName,
                otpCode = otp,
                postedAtMillis = chosen.postedAtMillis,
                dismissedAtMillis = dismissedAt,
                removalReason = reasonKey,
                retentionDays = retentionDays,
            )
            if (rowId > 0L) {
                NotificationVault.notifyChanged(this)
            }
        }
    }

    private fun pickRicherPayload(
        current: PayloadSnapshot?,
        cached: PayloadSnapshot?,
    ): PayloadSnapshot? {
        if (current == null) return cached
        if (cached == null) return current
        val currentScore = current.title.length + current.body.length
        val cachedScore = cached.title.length + cached.body.length
        return if (cachedScore > currentScore) cached else current
    }

    private fun extractPayload(sbn: StatusBarNotification, rankingMap: RankingMap?): PayloadSnapshot? {
        val notification = sbn.notification ?: return null
        val flags = notification.flags
        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0 ||
            (flags and Notification.FLAG_FOREGROUND_SERVICE) != 0 ||
            (flags and Notification.FLAG_GROUP_SUMMARY) != 0
        ) {
            return null
        }

        val extras = notification.extras ?: Bundle.EMPTY
        val title = firstNonBlank(
            extras.getCharSequence(Notification.EXTRA_TITLE_BIG),
            extras.getCharSequence(Notification.EXTRA_TITLE),
            extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE),
        )

        val messageLines = extractMessages(extras)
        val inboxLines = extractTextLines(extras)
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val plainText = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val subText = extras.getCharSequence(Notification.EXTRA_SUB_TEXT)?.toString()?.trim()

        val body = firstNonBlank(
            messageLines,
            inboxLines,
            bigText,
            plainText,
            subText,
        )

        if (title.isEmpty() && body.isEmpty()) return null

        val channelName = if (rankingMap != null) {
            val ranking = Ranking()
            if (rankingMap.getRanking(sbn.key, ranking)) {
                ranking.channel?.name?.toString()?.takeIf { it.isNotBlank() }
            } else {
                null
            }
        } else {
            null
        }

        return PayloadSnapshot(
            packageName = sbn.packageName,
            title = title,
            body = body,
            channelName = channelName,
            postedAtMillis = sbn.postTime,
        )
    }

    private fun extractMessages(extras: Bundle): String? {
        val raw = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            extras.getParcelableArray(Notification.EXTRA_MESSAGES, Parcelable::class.java)
        } else {
            @Suppress("DEPRECATION")
            extras.getParcelableArray(Notification.EXTRA_MESSAGES)
        } ?: return null

        val lines = raw.mapNotNull { item ->
            val bundle = item as? Bundle ?: return@mapNotNull null
            val text = bundle.getCharSequence("text")?.toString()?.trim()
            if (text.isNullOrEmpty()) return@mapNotNull null
            val senderPerson = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                bundle.getParcelable("sender_person", Person::class.java)
            } else {
                @Suppress("DEPRECATION")
                bundle.getParcelable<Person>("sender_person")
            }
            val sender = senderPerson?.name?.toString()?.trim()
                ?: bundle.getCharSequence("sender")?.toString()?.trim()
            if (sender.isNullOrEmpty()) text else "$sender: $text"
        }
        return if (lines.isEmpty()) null else lines.takeLast(5).joinToString("\n")
    }

    private fun extractTextLines(extras: Bundle): String? {
        val raw = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES) ?: return null
        val lines = raw.mapNotNull { it?.toString()?.trim()?.takeIf(String::isNotEmpty) }
        return if (lines.isEmpty()) null else lines.take(8).joinToString("\n")
    }

    private fun firstNonBlank(vararg candidates: CharSequence?): String {
        for (c in candidates) {
            val text = c?.toString()?.trim()
            if (!text.isNullOrEmpty()) return text
        }
        return ""
    }

    private fun resolveAppName(packageName: String): String {
        appNameCache[packageName]?.let { return it }
        val resolved = try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getApplicationInfo(packageName, 0)
            }
            packageManager.getApplicationLabel(info).toString().ifBlank { packageName }
        } catch (_: Exception) {
            packageName
        }
        appNameCache[packageName] = resolved
        return resolved
    }

    private fun mapReason(reason: Int): String = when (reason) {
        REASON_CANCEL -> "swiped"
        REASON_CANCEL_ALL -> "cleared_all"
        REASON_CLICK -> "tapped"
        REASON_APP_CANCEL, REASON_APP_CANCEL_ALL -> "app_cleared"
        REASON_TIMEOUT -> "timeout"
        REASON_SNOOZED -> "snoozed"
        else -> "other"
    }

    companion object {
        private const val MAX_CACHED_SNAPSHOTS = 256
    }
}
