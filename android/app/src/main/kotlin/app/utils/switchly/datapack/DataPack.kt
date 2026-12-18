package app.utils.switchly.datapack

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import android.util.Log
import app.utils.switchly.core.PrefKeys
import app.utils.switchly.core.SharedConfig
import app.utils.switchly.screentime.AppScreenTime
import app.utils.switchly.tiles.BalanceTile
import app.utils.switchly.tiles.DataPackTile
import app.utils.switchly.tiles.TileRefresher
import org.json.JSONObject
import java.util.concurrent.atomic.AtomicBoolean

/** Result of the last balance check, kept so the tile and app can show it later. */
data class BalanceResult(
    val ok: Boolean,
    val raw: String,
    val checkedAt: Long,
    val parsed: UssdBalance,
    /** Why it failed, in words a person can act on; null when [ok]. */
    val error: String?,
) {
    fun toMap(): Map<String, Any?> = mapOf(
        "ok" to ok,
        "raw" to raw,
        "checkedAt" to checkedAt,
        "balance" to parsed.balance,
        "data" to parsed.data,
        "dataBytes" to parsed.dataBytes,
        "validity" to parsed.validity,
        "summary" to parsed.summary,
        "error" to error,
    )
}

/** Data pack state and the USSD balance check, shared by tiles, alerts and the channel. */
object DataPack {
    private const val TAG = "DataPack"
    private const val KEY_LAST_BALANCE = "balance_last_result"
    private const val KEY_LAST_GOOD_BALANCE = "balance_last_good_result"
    private const val USSD_TIMEOUT_MS = 30_000L

    private val checking = AtomicBoolean(false)

    /** True while a USSD request is waiting for the operator's reply. */
    val isChecking: Boolean get() = checking.get()

    fun config(context: Context): DataPackConfig? =
        DataPackConfig.parse(SharedConfig.getString(context, PrefKeys.DATA_PACK_CONFIG))

    fun hasUsageAccess(context: Context) = AppScreenTime.hasUsageAccess(context)

    /** Null when no pack is set up or usage can't be read. */
    fun status(context: Context, now: Long = System.currentTimeMillis()): DataPackStatus? {
        val config = config(context) ?: return null
        if (!hasUsageAccess(context)) return null
        val start = DataPackMath.cycleStart(config, now)
        // Usage stops counting toward an expired pack at its expiry time.
        val end = minOf(now, DataPackMath.expiresAt(config, now))
        val measured = MobileDataUsage.totalBytes(context, start, end)
        return DataPackMath.status(config, measured, now)
    }

    /** What the phone measured this cycle, without the user's correction. */
    fun measuredThisCycle(context: Context, now: Long = System.currentTimeMillis()): Long {
        val config = config(context) ?: return 0L
        val start = DataPackMath.cycleStart(config, now)
        val end = minOf(now, DataPackMath.expiresAt(config, now))
        return MobileDataUsage.totalBytes(context, start, end)
    }

    fun statusMap(s: DataPackStatus): Map<String, Any> = mapOf(
        "cycleStart" to s.cycleStart,
        "expiresAt" to s.expiresAt,
        "usedBytes" to s.usedBytes,
        "remainingBytes" to s.remainingBytes,
        "totalBytes" to s.totalBytes,
        "percentUsed" to s.percentUsed,
        "expired" to s.expired,
        "daysLeft" to s.daysLeft,
        "dailyBudgetBytes" to s.dailyBudgetBytes,
    )

    // ---- Balance check (USSD) ----

    fun hasCallPermission(context: Context) =
        context.checkSelfPermission(Manifest.permission.CALL_PHONE) == PackageManager.PERMISSION_GRANTED

    /** The saved balance code, or the preset for the SIM, or null. */
    fun balanceCode(context: Context): String? {
        val raw = SharedConfig.getString(context, PrefKeys.BALANCE_CHECK_CONFIG)
        val saved = try {
            raw?.let { JSONObject(it).optString("ussdCode", "") }
        } catch (_: Exception) {
            null
        }
        if (!saved.isNullOrBlank()) return saved.trim()
        return UssdParser.presetFor(simOperator(context))?.balanceCode
    }

    fun simOperator(context: Context): String? {
        val tm = context.getSystemService(TelephonyManager::class.java) ?: return null
        return tm.simOperator?.takeIf { it.isNotBlank() }
    }

    fun carrierInfo(context: Context): Map<String, Any?> {
        val tm = context.getSystemService(TelephonyManager::class.java)
        val op = simOperator(context)
        val preset = UssdParser.presetFor(op)
        return mapOf(
            "simOperator" to op,
            "simName" to (tm?.simOperatorName?.takeIf { it.isNotBlank() } ?: preset?.name),
            "presetName" to preset?.name,
            "presetCode" to preset?.balanceCode,
            "hasSim" to (tm?.simState == TelephonyManager.SIM_STATE_READY),
            "hasTelephony" to context.packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY),
        )
    }

    /** The most recent check, which may have failed. */
    fun lastBalance(context: Context): BalanceResult? = readBalance(context, KEY_LAST_BALANCE)

    /** The most recent successful check, still worth showing after a later one fails. */
    fun lastGoodBalance(context: Context): BalanceResult? =
        readBalance(context, KEY_LAST_GOOD_BALANCE) ?: lastBalance(context)?.takeIf { it.ok }

    private fun readBalance(context: Context, key: String): BalanceResult? {
        val raw = SharedConfig.nativeState(context).getString(key, null) ?: return null
        return try {
            val o = JSONObject(raw)
            val text = o.optString("raw", "")
            BalanceResult(
                ok = o.optBoolean("ok", false),
                raw = text,
                checkedAt = o.optLong("checkedAt", 0L),
                parsed = UssdParser.parse(text),
                error = if (o.isNull("error")) null else o.optString("error"),
            )
        } catch (_: Exception) {
            null
        }
    }

    private fun saveLastBalance(context: Context, result: BalanceResult) {
        val o = JSONObject()
            .put("ok", result.ok)
            .put("raw", result.raw)
            .put("checkedAt", result.checkedAt)
            .put("error", result.error ?: JSONObject.NULL)
        SharedConfig.nativeState(context).edit().apply {
            putString(KEY_LAST_BALANCE, o.toString())
            if (result.ok) putString(KEY_LAST_GOOD_BALANCE, o.toString())
        }.apply()
    }

    /**
     * Sends [code] (or the saved balance code) and calls [onDone] on the main thread with the
     * reply. Only one request runs at a time; a second call while one is pending gets an error.
     */
    fun checkBalance(context: Context, code: String? = null, onDone: (BalanceResult) -> Unit) {
        val app = context.applicationContext
        val main = Handler(Looper.getMainLooper())
        fun finish(result: BalanceResult) {
            saveLastBalance(app, result)
            checking.set(false)
            TileRefresher.refresh(app, BalanceTile::class.java)
            main.post { onDone(result) }
        }
        fun fail(message: String) = BalanceResult(false, "", System.currentTimeMillis(), UssdParser.parse(null), message)

        val ussd = (code ?: balanceCode(app))?.trim()
        if (!UssdParser.isValidCode(ussd)) {
            main.post { onDone(fail("Set a balance code such as *400# first.")) }
            return
        }
        if (!hasCallPermission(app)) {
            main.post { onDone(fail("Allow Switchly to make calls so it can send the balance code.")) }
            return
        }
        if (!checking.compareAndSet(false, true)) {
            main.post { onDone(fail("A balance check is already running.")) }
            return
        }
        TileRefresher.refresh(app, BalanceTile::class.java)

        val tm = app.getSystemService(TelephonyManager::class.java)
        if (tm == null) {
            finish(fail("This device can't send USSD codes."))
            return
        }

        val done = AtomicBoolean(false)
        val timeout = Runnable {
            if (done.compareAndSet(false, true)) {
                finish(fail("No reply from the operator. Check signal and try again."))
            }
        }
        main.postDelayed(timeout, USSD_TIMEOUT_MS)

        try {
            tm.sendUssdRequest(
                ussd!!,
                object : TelephonyManager.UssdResponseCallback() {
                    override fun onReceiveUssdResponse(
                        telephonyManager: TelephonyManager,
                        request: String,
                        response: CharSequence,
                    ) {
                        if (!done.compareAndSet(false, true)) return
                        main.removeCallbacks(timeout)
                        val text = response.toString().trim()
                        finish(BalanceResult(true, text, System.currentTimeMillis(), UssdParser.parse(text), null))
                    }

                    override fun onReceiveUssdResponseFailed(
                        telephonyManager: TelephonyManager,
                        request: String,
                        failureCode: Int,
                    ) {
                        if (!done.compareAndSet(false, true)) return
                        main.removeCallbacks(timeout)
                        val message = when (failureCode) {
                            TelephonyManager.USSD_ERROR_SERVICE_UNAVAIL ->
                                "Mobile network isn't available. Check that a SIM is inserted and has signal."
                            else -> "The operator didn't accept $ussd. Check the code and try again."
                        }
                        finish(fail(message))
                    }
                },
                main,
            )
        } catch (e: SecurityException) {
            Log.w(TAG, "USSD refused", e)
            if (done.compareAndSet(false, true)) {
                main.removeCallbacks(timeout)
                finish(fail("Allow Switchly to make calls so it can send the balance code."))
            }
        } catch (e: Exception) {
            Log.w(TAG, "USSD failed", e)
            if (done.compareAndSet(false, true)) {
                main.removeCallbacks(timeout)
                finish(fail("This device can't send USSD codes."))
            }
        }
    }

    /** Pushes fresh values to both tiles. */
    fun refreshTiles(context: Context) {
        TileRefresher.refresh(context, DataPackTile::class.java)
        TileRefresher.refresh(context, BalanceTile::class.java)
    }
}
