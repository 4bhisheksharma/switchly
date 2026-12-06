package app.utils.switchly.payments

import android.content.Context
import android.content.res.ColorStateList
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowInsets
import android.widget.FrameLayout
import android.widget.HorizontalScrollView
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import app.utils.switchly.R
import java.util.concurrent.ConcurrentHashMap
import kotlin.concurrent.thread
import kotlin.math.roundToInt

/**
 * Responsive QR overlay view: adapts card proportions, safe insets, typography, and controls
 * across compact phones, tall payment screenshots, landscape orientation, tablets, and cutouts.
 */
class QrView(
    private val context: Context,
    private val qrs: List<PaymentQr>,
    initialFullBrightness: Boolean,
    private val onToggleBrightness: (Boolean) -> Unit,
    private val onClose: () -> Unit,
) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private val bitmapCache = ConcurrentHashMap<String, Bitmap>()

    @Volatile
    private var disposed = false

    private var selectedIndex = 0
    private var currentBitmap: Bitmap? = null
    private var isCompactWidth = false

    private var safeLeft = 0
    private var safeTop = 0
    private var safeRight = 0
    private var safeBottom = 0

    private val image = ImageView(context).apply {
        scaleType = ImageView.ScaleType.FIT_CENTER
    }
    private val errorLabel = TextView(context).apply {
        text = "Could not load QR image"
        setTextColor(Color.parseColor("#374151"))
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
        typeface = Typeface.DEFAULT_BOLD
        gravity = Gravity.CENTER
        visibility = View.GONE
    }
    private val card = FrameLayout(context).apply {
        background = GradientDrawable().apply {
            setColor(Color.WHITE)
            cornerRadius = dp(24f)
        }
        isClickable = true
        addView(image, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.CENTER))
        addView(errorLabel, FrameLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT, Gravity.CENTER))
    }
    private val name = TextView(context).apply {
        setTextColor(Color.WHITE)
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
        typeface = Typeface.DEFAULT_BOLD
        gravity = Gravity.CENTER
        maxLines = 2
        ellipsize = TextUtils.TruncateAt.END
    }
    private val hintLabel = TextView(context).apply {
        text = "Tap outside to close"
        setTextColor(Color.argb(150, 255, 255, 255))
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
        gravity = Gravity.CENTER
    }

    private val chips = mutableListOf<TextView>()
    private var chipsScroll: HorizontalScrollView? = null
    private val topSpacer = View(context)
    private val bottomSpacer = View(context)

    private var isFullBrightness = initialFullBrightness
    private val topBarView: LinearLayout
    private lateinit var brightnessIcon: ImageView
    private lateinit var brightnessLabel: TextView
    private lateinit var brightnessPill: LinearLayout

    private val column = LinearLayout(context).apply {
        orientation = LinearLayout.VERTICAL
        gravity = Gravity.CENTER_HORIZONTAL
        setOnClickListener { onClose() }
    }

    private val scroll = ScrollView(context).apply {
        isFillViewport = true
        isVerticalScrollBarEnabled = false
        setOnClickListener { onClose() }
    }

    val root: FrameLayout = ResponsiveRoot(context).apply {
        setOnClickListener { onClose() }
    }

    init {
        topBarView = buildTopBar()

        column.addView(topSpacer, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))
        column.addView(topBarView, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))

        if (qrs.size > 1) {
            chipsScroll = buildChipRow()
            column.addView(chipsScroll, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT))
        }

        column.addView(card, LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT))
        column.addView(name, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        column.addView(hintLabel, LinearLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        column.addView(bottomSpacer, LinearLayout.LayoutParams(MATCH_PARENT, 0, 1f))

        scroll.addView(column, FrameLayout.LayoutParams(MATCH_PARENT, WRAP_CONTENT))
        root.addView(scroll, FrameLayout.LayoutParams(MATCH_PARENT, MATCH_PARENT))

        root.setOnApplyWindowInsetsListener { _, insets ->
            updateSafeInsets(insets)
            insets
        }
        root.requestApplyInsets()

        select(0)
        preloadOtherQrs()
    }

    fun dispose() {
        disposed = true
        mainHandler.removeCallbacksAndMessages(null)
    }

    private fun updateSafeInsets(insets: WindowInsets) {
        val left: Int
        val top: Int
        val right: Int
        val bottom: Int
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val combined = insets.getInsetsIgnoringVisibility(
                WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
            )
            left = combined.left
            top = combined.top
            right = combined.right
            bottom = combined.bottom
        } else {
            @Suppress("DEPRECATION")
            val cutout = insets.displayCutout
            @Suppress("DEPRECATION")
            left = maxOf(insets.systemWindowInsetLeft, cutout?.safeInsetLeft ?: 0)
            @Suppress("DEPRECATION")
            top = maxOf(insets.systemWindowInsetTop, cutout?.safeInsetTop ?: 0)
            @Suppress("DEPRECATION")
            right = maxOf(insets.systemWindowInsetRight, cutout?.safeInsetRight ?: 0)
            @Suppress("DEPRECATION")
            bottom = maxOf(insets.systemWindowInsetBottom, cutout?.safeInsetBottom ?: 0)
        }
        if (left != safeLeft || top != safeTop || right != safeRight || bottom != safeBottom) {
            safeLeft = left
            safeTop = top
            safeRight = right
            safeBottom = bottom
            root.requestLayout()
        }
    }

    private fun buildTopBar(): LinearLayout {
        val bar = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            isClickable = true
        }

        val closeBtn = ImageView(context).apply {
            setImageResource(R.drawable.ic_close)
            setColorFilter(Color.WHITE)
            contentDescription = "Close"
            background = pillRippleDrawable(Color.argb(45, 255, 255, 255))
            val pad = dpPx(13f)
            setPadding(pad, pad, pad, pad)
            val size = dpPx(48f)
            layoutParams = LinearLayout.LayoutParams(size, size)
            setOnClickListener { onClose() }
        }
        bar.addView(closeBtn)

        val spacer = View(context).apply {
            layoutParams = LinearLayout.LayoutParams(dpPx(8f), 1, 1f)
        }
        bar.addView(spacer)

        brightnessIcon = ImageView(context).apply {
            val size = dpPx(18f)
            layoutParams = LinearLayout.LayoutParams(size, size).apply {
                marginEnd = dpPx(6f)
            }
        }

        brightnessLabel = TextView(context).apply {
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 1
            ellipsize = TextUtils.TruncateAt.END
        }

        brightnessPill = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            minimumHeight = dpPx(40f)
            val h = dpPx(14f)
            val v = dpPx(8f)
            setPadding(h, v, h, v)
            background = pillRippleDrawable(Color.argb(45, 255, 255, 255))
            addView(brightnessIcon)
            addView(brightnessLabel)
            setOnClickListener {
                isFullBrightness = !isFullBrightness
                updateBrightnessUi()
                onToggleBrightness(isFullBrightness)
            }
        }
        updateBrightnessUi()
        bar.addView(
            brightnessPill,
            LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT),
        )

        return bar
    }

    private fun updateBrightnessUi() {
        if (isFullBrightness) {
            brightnessIcon.setImageResource(R.drawable.ic_brightness_high)
            brightnessIcon.setColorFilter(Color.parseColor("#FDE047"))
            brightnessLabel.text = if (isCompactWidth) "Max" else "Max Brightness"
            brightnessLabel.setTextColor(Color.WHITE)
        } else {
            brightnessIcon.setImageResource(R.drawable.ic_brightness_normal)
            brightnessIcon.setColorFilter(Color.parseColor("#9CA3AF"))
            brightnessLabel.text = if (isCompactWidth) "Normal" else "Normal Brightness"
            brightnessLabel.setTextColor(Color.parseColor("#D1D5DB"))
        }
    }

    private fun buildChipRow(): HorizontalScrollView {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }
        qrs.forEachIndexed { index, qr ->
            val chip = TextView(context).apply {
                text = qr.name
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
                typeface = Typeface.DEFAULT_BOLD
                maxLines = 1
                ellipsize = TextUtils.TruncateAt.END
                maxWidth = dpPx(180f)
                minimumHeight = dpPx(40f)
                gravity = Gravity.CENTER
                val h = dpPx(16f)
                val v = dpPx(8f)
                setPadding(h, v, h, v)
                setOnClickListener { select(index) }
            }
            chips += chip
            row.addView(
                chip,
                LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply {
                    marginEnd = if (index == qrs.lastIndex) 0 else dpPx(8f)
                },
            )
        }
        return HorizontalScrollView(context).apply {
            isHorizontalScrollBarEnabled = false
            isClickable = true
            addView(row)
        }
    }

    private fun select(index: Int) {
        selectedIndex = index
        val qr = qrs[index]
        name.text = qr.name

        chips.forEachIndexed { i, chip ->
            val selected = i == index
            chip.setTextColor(if (selected) Color.BLACK else Color.WHITE)
            chip.background = pillRippleDrawable(
                fillColor = if (selected) Color.WHITE else Color.argb(40, 255, 255, 255),
                rippleColor = Color.argb(60, if (selected) 0 else 255, if (selected) 0 else 255, if (selected) 0 else 255),
            )
        }

        val targetChip = chips.getOrNull(index)
        val scroller = chipsScroll
        if (targetChip != null && scroller != null) {
            scroller.post {
                val x = (targetChip.left - (scroller.width - targetChip.width) / 2).coerceAtLeast(0)
                scroller.smoothScrollTo(x, 0)
            }
        }

        val cached = bitmapCache[qr.path]
        if (cached != null) {
            showBitmap(cached)
        } else {
            val decoded = decode(qr.path)
            if (decoded != null) {
                bitmapCache[qr.path] = decoded
                showBitmap(decoded)
            } else {
                currentBitmap = null
                image.setImageDrawable(null)
                image.visibility = View.GONE
                errorLabel.visibility = View.VISIBLE
                root.requestLayout()
            }
        }
    }

    private fun showBitmap(bitmap: Bitmap) {
        currentBitmap = bitmap
        errorLabel.visibility = View.GONE
        image.visibility = View.VISIBLE
        image.setImageBitmap(bitmap)
        root.requestLayout()
    }

    private fun preloadOtherQrs() {
        if (qrs.size <= 1) return
        thread(name = "qr-preload") {
            for (qr in qrs) {
                if (disposed) return@thread
                if (bitmapCache.containsKey(qr.path)) continue
                decode(qr.path)?.let { bmp ->
                    bitmapCache[qr.path] = bmp
                }
            }
        }
    }

    /** Downsamples large screenshots; a QR needs ~1000px at most. */
    private fun decode(path: String): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
        var sample = 1
        while (bounds.outWidth / (sample * 2) >= 1000 && bounds.outHeight / (sample * 2) >= 1000) {
            sample *= 2
        }
        return BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
    }

    private fun pillRippleDrawable(
        fillColor: Int,
        rippleColor: Int = Color.argb(70, 255, 255, 255),
    ): RippleDrawable {
        val shape = GradientDrawable().apply {
            cornerRadius = dp(99f)
            setColor(fillColor)
        }
        return RippleDrawable(ColorStateList.valueOf(rippleColor), shape, shape)
    }

    private fun dp(value: Float): Float =
        TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, context.resources.displayMetrics)

    private fun dpPx(value: Float): Int = dp(value).roundToInt()

    /**
     * Measures the QR card dimensions against actual viewport width, height, safe insets,
     * and the active QR's aspect ratio so neither tall screenshots nor landscape views overflow.
     */
    private inner class ResponsiveRoot(context: Context) : FrameLayout(context) {
        override fun onMeasure(widthMeasureSpec: Int, heightMeasureSpec: Int) {
            val viewW = MeasureSpec.getSize(widthMeasureSpec)
            val viewH = MeasureSpec.getSize(heightMeasureSpec)
            if (viewW > 0 && viewH > 0) {
                applyResponsiveSizing(viewW, viewH)
            }
            super.onMeasure(widthMeasureSpec, heightMeasureSpec)
        }

        private fun applyResponsiveSizing(viewW: Int, viewH: Int) {
            val safeW = (viewW - safeLeft - safeRight).coerceAtLeast(dpPx(200f))
            val safeH = (viewH - safeTop - safeBottom).coerceAtLeast(dpPx(200f))

            val narrowWidth = safeW < dpPx(330f)
            if (narrowWidth != isCompactWidth) {
                isCompactWidth = narrowWidth
                updateBrightnessUi()
            }

            val isShortHeight = safeH < dpPx(520f)
            val hPad = dpPx(if (safeW < dpPx(360f)) 16f else 24f)
            val vPad = dpPx(if (isShortHeight) 14f else 22f)
            column.setPadding(
                safeLeft + hPad,
                safeTop + vPad,
                safeRight + hPad,
                safeBottom + vPad,
            )

            val contentW = (safeW - hPad * 2).coerceAtLeast(dpPx(160f))
            val contentH = (safeH - vPad * 2).coerceAtLeast(dpPx(160f))
            val gap = dpPx(if (isShortHeight) 10f else 18f)

            val barW = minOf(contentW, dpPx(520f))
            (topBarView.layoutParams as LinearLayout.LayoutParams).apply {
                width = barW
                bottomMargin = gap
            }

            chipsScroll?.let { scroller ->
                (scroller.layoutParams as LinearLayout.LayoutParams).apply {
                    width = WRAP_CONTENT
                    bottomMargin = gap
                }
            }

            name.setTextSize(TypedValue.COMPLEX_UNIT_SP, if (isShortHeight) 18f else 22f)
            (name.layoutParams as LinearLayout.LayoutParams).apply {
                width = barW
                topMargin = gap
            }
            (hintLabel.layoutParams as LinearLayout.LayoutParams).apply {
                width = barW
                topMargin = dpPx(if (isShortHeight) 4f else 8f)
            }

            val cardPad = dpPx(if (isShortHeight || safeW < dpPx(360f)) 14f else 20f)
            card.setPadding(cardPad, cardPad, cardPad, cardPad)

            val cardRadius = dp(if (isShortHeight) 20f else 26f)
            (card.background as? GradientDrawable)?.cornerRadius = cardRadius

            val wSpec = MeasureSpec.makeMeasureSpec(barW, MeasureSpec.AT_MOST)
            val hSpec = MeasureSpec.makeMeasureSpec(contentH, MeasureSpec.UNSPECIFIED)
            topBarView.measure(wSpec, hSpec)
            chipsScroll?.measure(MeasureSpec.makeMeasureSpec(contentW, MeasureSpec.AT_MOST), hSpec)
            name.measure(wSpec, hSpec)
            hintLabel.measure(wSpec, hSpec)

            var fixedH = topBarView.measuredHeight + gap + name.measuredHeight + gap +
                hintLabel.measuredHeight + dpPx(if (isShortHeight) 4f else 8f)
            if (chipsScroll != null) {
                fixedH += chipsScroll!!.measuredHeight + gap
            }

            val maxCardW = minOf(contentW, dpPx(420f))
            val boxW = (maxCardW - cardPad * 2).coerceAtLeast(dpPx(120f))
            val boxH = (contentH - fixedH - cardPad * 2).coerceAtLeast(dpPx(140f))

            val bmp = currentBitmap
            val targetW: Int
            val targetH: Int
            if (bmp != null) {
                val bw = bmp.width.coerceAtLeast(1).toFloat()
                val bh = bmp.height.coerceAtLeast(1).toFloat()
                val scale = minOf(boxW.toFloat() / bw, boxH.toFloat() / bh)
                targetW = (bw * scale).roundToInt().coerceAtLeast(1)
                targetH = (bh * scale).roundToInt().coerceAtLeast(1)
            } else {
                val side = minOf(boxW, boxH)
                targetW = side
                targetH = side
            }

            val imgLp = image.layoutParams as FrameLayout.LayoutParams
            if (imgLp.width != targetW || imgLp.height != targetH) {
                imgLp.width = targetW
                imgLp.height = targetH
            }
            val errLp = errorLabel.layoutParams as FrameLayout.LayoutParams
            errLp.width = targetW
            errLp.height = targetH
        }
    }
}
