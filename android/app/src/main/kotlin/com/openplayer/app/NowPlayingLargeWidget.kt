package com.openplayer.app

class NowPlayingLargeWidget : NowPlayingWidget() {
    override val layoutResId: Int get() = R.layout.widget_now_playing_large
    override val isLarge: Boolean get() = true
}
