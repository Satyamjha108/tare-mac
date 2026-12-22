package com.satyamjha.taredroid

import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.SweepGradient
import android.util.AttributeSet
import android.view.View
import androidx.core.content.ContextCompat
import kotlin.math.min

class StorageGaugeView @JvmOverloads constructor(
    context: Context,
    attrs: AttributeSet? = null,
    defStyleAttr: Int = 0
) : View(context, attrs, defStyleAttr) {

    var usedFraction: Float = 0f
        set(value) {
            field = value.coerceIn(0f, 1f)
            invalidate()
        }

    var centerValue: String = "0 B"
        set(value) {
            field = value
            invalidate()
        }

    var centerLabel: String = "reclaimable"
        set(value) {
            field = value
            invalidate()
        }

    private val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        color = 0x1AFFFFFF
        strokeCap = Paint.Cap.ROUND
    }

    private val arcPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }

    private val valuePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ContextCompat.getColor(context, R.color.text_primary)
        textAlign = Paint.Align.CENTER
        isFakeBoldText = true
    }

    private val labelPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = ContextCompat.getColor(context, R.color.accent_lime)
        textAlign = Paint.Align.CENTER
    }

    private val rect = RectF()

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val size = min(width, height).toFloat()
        val stroke = size * 0.095f
        val pad = stroke / 2f + 4f
        rect.set(
            (width - size) / 2f + pad,
            (height - size) / 2f + pad,
            (width + size) / 2f - pad,
            (height + size) / 2f - pad
        )

        trackPaint.strokeWidth = stroke
        arcPaint.strokeWidth = stroke

        val lime = ContextCompat.getColor(context, R.color.accent_lime)
        val teal = ContextCompat.getColor(context, R.color.accent_teal)
        arcPaint.shader = SweepGradient(width / 2f, height / 2f, intArrayOf(lime, teal, lime), null)

        canvas.drawArc(rect, 0f, 360f, false, trackPaint)
        canvas.drawArc(rect, -90f, usedFraction * 360f, false, arcPaint)

        valuePaint.textSize = size * 0.145f
        labelPaint.textSize = size * 0.08f
        canvas.drawText(centerValue, width / 2f, height / 2f + size * 0.03f, valuePaint)
        canvas.drawText(centerLabel, width / 2f, height / 2f + size * 0.14f, labelPaint)
    }
}
