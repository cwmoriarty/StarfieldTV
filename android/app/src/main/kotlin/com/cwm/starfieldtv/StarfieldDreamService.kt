package com.cwm.starfieldtv

import android.service.dreams.DreamService

/** Official Android / Google TV system screensaver (Settings -> Screen saver -> StarfieldTV). */
class StarfieldDreamService : DreamService() {
    private var dreamView: StarfieldDreamView? = null

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        isInteractive = false
        isFullscreen = true
        isScreenBright = true
        val view = StarfieldDreamView(this, StarfieldPreferences.load(this))
        dreamView = view
        setContentView(view)
    }

    override fun onDreamingStarted() {
        super.onDreamingStarted()
        dreamView?.startAnimation()
    }

    override fun onDreamingStopped() {
        dreamView?.stopAnimation()
        super.onDreamingStopped()
    }

    override fun onDetachedFromWindow() {
        dreamView?.stopAnimation()
        dreamView = null
        super.onDetachedFromWindow()
    }
}
