package io.github.vocal.overlay

import android.accessibilityservice.AccessibilityService
import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Insets
import android.graphics.Rect
import android.hardware.display.DisplayManager
import android.view.Display
import android.view.Gravity
import android.view.WindowManager
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.ComposeView
import io.github.vocal.core.BubblePlacement
import io.github.vocal.core.BubbleState
import io.github.vocal.core.Presence
import io.github.vocal.core.ReelMotion
import io.github.vocal.core.ScreenShape
import kotlin.math.roundToInt
import kotlinx.coroutines.flow.StateFlow

class BubbleWindow(
    service: AccessibilityService,
    private val placement: BubblePlacement,
    private val downloadFraction: StateFlow<Float?>,
    private val tapped: (gestureDownAt: Long) -> Unit,
    private val longPressed: () -> Unit,
) {
    private val displays = service.getSystemService(DisplayManager::class.java)
    private val reel = ReelMotion()
    private val window = OverlayWindow<BubbleDrag>(
        service,
        overlayParams(WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS).apply {
            layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        },
        ::position,
    )

    private var rendered by mutableStateOf(
        BubbleShown(BubbleState.Idle, labelVisible = false, reduceMotion = false, edgeRight = true),
    )

    private var keyboardTop: Int? = null
    private var dragX = 0f
    private var dragY = 0f

    var displayId = Display.DEFAULT_DISPLAY
        private set

    fun show(displayId: Int, keyboardTop: Int?) {
        this.keyboardTop = keyboardTop
        if (window.shown != null && displayId != this.displayId) remove()
        this.displayId = displayId
    }

    fun render(state: BubbleState, presence: Presence, labelVisible: Boolean, reduceMotion: Boolean) {
        rendered = rendered.copy(state = state, labelVisible = labelVisible, reduceMotion = reduceMotion)
        if (presence == Presence.Hidden) {
            window.leave()
            return
        }
        if (window.shown == null) {
            add(displayId)
            return
        }
        window.enter()
        window.place()
    }

    fun remove() = window.remove()

    private fun add(displayId: Int) {
        val display = displays.getDisplay(displayId) ?: return
        window.add(display, ::bubble)
    }

    private fun bubble(context: Context): BubbleDrag {
        lateinit var frame: BubbleDrag
        val content = ComposeView(context).apply {
            setPadding(0, 0, 0, BubbleFrame.px(BubbleFrame.RISE_ROOM_DP, resources.displayMetrics.density))
            setContent {
                LiveBubble(
                    rendered,
                    window.present,
                    downloadFraction,
                    reel,
                    BubbleFrame.BUBBLE_DP,
                    onEntered = window::entered,
                    onLeft = { window.left(frame) },
                ) {
                    if (window.takesTaps) tapped(frame.gestureDownAt)
                }
            }
        }
        frame = BubbleDrag(context, ::dragged, ::dropped) { if (window.takesTaps) longPressed() }.apply { addView(content) }
        return frame
    }

    @SuppressLint("RtlHardcoded")
    private fun position(frame: BubbleDrag, manager: WindowManager): Boolean {
        val metrics = manager.currentWindowMetrics
        val screen = metrics.bounds
        val density = frame.resources.displayMetrics.density
        val spot = placement.spot(shapeOf(screen, density))
        val place = BubbleFrame.place(screen.height(), metrics.bars().edges(), keyboardTop, spot, density, dragX, dragY)
        val gravity = Gravity.TOP or if (place.edgeRight) Gravity.RIGHT else Gravity.LEFT
        rendered = rendered.copy(edgeRight = place.edgeRight)
        val params = window.params
        if (params.gravity == gravity && params.x == place.x && params.y == place.y) return false
        params.gravity = gravity
        params.x = place.x
        params.y = place.y
        return true
    }

    private fun dragged(dxPx: Float, dyPx: Float) {
        if (!window.takesTaps) return
        dragX = dxPx
        dragY = dyPx
        window.place()
    }

    private fun dropped() {
        val frame = window.shown ?: return
        if (!window.takesTaps) {
            dragX = 0f
            dragY = 0f
            return
        }
        val screen = checkNotNull(window.manager).currentWindowMetrics.bounds
        val density = frame.resources.displayMetrics.density
        val place = BubblePlace(rendered.edgeRight, window.params.x, window.params.y)
        val (centreX, centreY) = BubbleFrame.dropCentreDp(screen.width(), place, frame.width, frame.height, density)
        dragX = 0f
        dragY = 0f
        placement.dropped(shapeOf(screen, density), centreX, centreY)
        window.place()
    }

    private fun shapeOf(screen: Rect, density: Float): ScreenShape =
        ScreenShape((screen.width() / density).roundToInt(), (screen.height() / density).roundToInt())

    private fun Insets.edges(): ScreenEdges = ScreenEdges(left, top, right, bottom)
}
