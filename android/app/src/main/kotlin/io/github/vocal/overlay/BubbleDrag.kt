package io.github.vocal.overlay

import android.annotation.SuppressLint
import android.content.Context
import android.view.MotionEvent
import android.view.ViewConfiguration
import android.widget.FrameLayout
import kotlin.math.hypot

@SuppressLint("ViewConstructor", "ClickableViewAccessibility")
class BubbleDrag(
    context: Context,
    private val moved: (dxPx: Float, dyPx: Float) -> Unit,
    private val dropped: () -> Unit,
    private val longPressed: () -> Unit,
) : FrameLayout(context) {
    private val slop = ViewConfiguration.get(context).scaledTouchSlop
    private val hold = Runnable {
        held = true
        longPressed()
    }
    private var downX = 0f
    private var downY = 0f
    private var dragging = false
    private var held = false

    var gestureDownAt = 0L
        private set

    override fun onInterceptTouchEvent(event: MotionEvent): Boolean {
        val wasHeld = held
        follow(event)
        return wasHeld || dragging || held
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        val claimed = dragging || held
        follow(event)
        return claimed || dragging || held
    }

    override fun onDetachedFromWindow() {
        removeCallbacks(hold)
        super.onDetachedFromWindow()
    }

    private fun follow(event: MotionEvent) {
        when (event.actionMasked) {
            MotionEvent.ACTION_DOWN -> {
                gestureDownAt = event.downTime
                downX = event.rawX
                downY = event.rawY
                dragging = false
                held = false
                removeCallbacks(hold)
                postDelayed(hold, ViewConfiguration.getLongPressTimeout().toLong())
            }
            MotionEvent.ACTION_MOVE -> {
                if (held) return
                val dx = event.rawX - downX
                val dy = event.rawY - downY
                if (!dragging && hypot(dx, dy) > slop) {
                    dragging = true
                    removeCallbacks(hold)
                }
                if (dragging) moved(dx, dy)
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_CANCEL -> {
                removeCallbacks(hold)
                if (dragging) dropped()
                dragging = false
                held = false
            }
        }
    }
}
