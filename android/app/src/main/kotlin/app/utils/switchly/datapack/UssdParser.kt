package app.utils.switchly.datapack

import java.util.Locale

/** The useful parts of an operator's USSD reply. Any field can be missing. */
data class UssdBalance(
    /** "Rs 45.20" */
    val balance: String?,
    /** "1.5 GB" as written by the operator, normalised to "<number> <unit>". */
    val data: String?,
    /** [data] in bytes (decimal units), for correcting the data pack. */
    val dataBytes: Long?,
    /** The validity text as written, e.g. "2026-12-20". */
    val validity: String?,
) {
    /** Short text for a tile label, e.g. "Rs 45.20 · 1.5 GB", or null if nothing was found. */
    val summary: String?
        get() = listOfNotNull(balance, data).joinToString(" · ").ifEmpty { null }
}

/**
 * Pulls balance, data and validity out of free-form operator text. Replies differ between
 * operators and change without notice, so this looks for patterns instead of fixed layouts,
 * and callers always keep the raw text to show as well.
 */
object UssdParser {
    // "Rs 45.20", "Rs.45", "NPR 1,234.50", "NRs. 10" (not inside words like "hours").
    private val currency = Regex(
        """(?<![A-Za-z])(?:rs|npr|nrs)\.?\s*:?\s*([0-9][0-9,]*(?:\.[0-9]+)?)""",
        RegexOption.IGNORE_CASE,
    )

    // "Balance is 45.20", "Main Bal: 45.2", "balance 45" when no currency word is present,
    // but not "Data balance: 1.5GB" (that number is data, not money).
    private val balanceWord = Regex(
        """(?:balance|bal)\.?\s*(?:is|:|=)?\s*([0-9][0-9,]*(?:\.[0-9]+)?)(?![0-9.,]*\s*(?:GB|MB|KB)\b)""",
        RegexOption.IGNORE_CASE,
    )

    // "1.5GB", "500 MB", "1,024.5 MB", "300 KB".
    private val data = Regex(
        """([0-9][0-9,]*(?:\.[0-9]+)?)\s*(GB|MB|KB)\b""",
        RegexOption.IGNORE_CASE,
    )

    // "valid till 2026-12-20", "Validity: 20/12/2026 23:59", "expires on 2026.12.20".
    private val validity = Regex(
        """(?:valid(?:ity)?|expir(?:y|es|ing)?)\s*(?:till|until|upto|up to|on|date)?\s*:?\s*""" +
            """([0-9]{1,4}[-/.][0-9]{1,2}[-/.][0-9]{1,4}(?:\s+[0-9]{1,2}:[0-9]{2}(?::[0-9]{2})?)?)""",
        RegexOption.IGNORE_CASE,
    )

    fun parse(raw: String?): UssdBalance {
        val text = raw?.trim().orEmpty()
        if (text.isEmpty()) return UssdBalance(null, null, null, null)

        val amount = (currency.find(text) ?: balanceWord.find(text))
            ?.groupValues?.get(1)
            ?.replace(",", "")
            ?.toDoubleOrNull()
        val balance = amount?.let { "Rs " + String.format(Locale.US, "%.2f", it) }

        val dataMatch = data.find(text)
        val dataNumber = dataMatch?.groupValues?.get(1)?.replace(",", "")?.toDoubleOrNull()
        val unit = dataMatch?.groupValues?.get(2)?.uppercase(Locale.US)
        val dataBytes = if (dataNumber != null && unit != null) {
            val multiplier = when (unit) {
                "GB" -> DataPackMath.GB
                "MB" -> DataPackMath.MB
                else -> DataPackMath.KB
            }
            (dataNumber * multiplier).toLong()
        } else {
            null
        }
        val dataText = if (dataNumber != null && unit != null) "${trimNumber(dataNumber)} $unit" else null

        val validityText = validity.find(text)?.groupValues?.get(1)?.trim()

        return UssdBalance(balance, dataText, dataBytes, validityText)
    }

    private fun trimNumber(n: Double): String =
        if (n == Math.floor(n)) n.toLong().toString() else String.format(Locale.US, "%.2f", n).trimEnd('0').trimEnd('.')

    /** True for codes Android can send as USSD: starts with * or #, ends with #, only digits, * and #. */
    fun isValidCode(code: String?): Boolean {
        val c = code?.trim().orEmpty()
        return c.length in 3..40 && Regex("""^[*#][0-9*#]*#$""").matches(c)
    }

    /** Default balance code for a SIM's MCC+MNC (Nepal: 429-01 Nepal Telecom, 429-02 Ncell). */
    fun presetFor(simOperator: String?): CarrierPreset? = when (simOperator) {
        "42901" -> CarrierPreset("Nepal Telecom", "*400#")
        "42902" -> CarrierPreset("Ncell", "*101#")
        else -> null
    }
}

data class CarrierPreset(val name: String, val balanceCode: String)
