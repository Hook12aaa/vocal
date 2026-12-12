package io.github.vocal.core

class OverlayPassage {
    var stage = OverlayStage.Gone
        private set

    val present: Boolean
        get() = stage == OverlayStage.Entering || stage == OverlayStage.Shown

    val takesTaps: Boolean
        get() = present

    fun enter() {
        if (stage == OverlayStage.Gone || stage == OverlayStage.Leaving) stage = OverlayStage.Entering
    }

    fun entered() {
        if (stage == OverlayStage.Entering) stage = OverlayStage.Shown
    }

    fun leave() {
        if (present) stage = OverlayStage.Leaving
    }

    fun left(): Boolean {
        if (stage != OverlayStage.Leaving) return false
        stage = OverlayStage.Gone
        return true
    }

    fun removed() {
        stage = OverlayStage.Gone
    }
}
