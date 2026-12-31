package com.forgetube

import android.annotation.SuppressLint
import android.app.Activity
import android.content.pm.ActivityInfo
import android.graphics.Color
import android.os.Bundle
import android.view.View
import android.view.WindowManager
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.FrameLayout
import android.widget.ProgressBar
import java.io.ByteArrayInputStream
import java.net.HttpURLConnection
import java.net.URL

/**
 * Fullscreen WebView player with two layers of ad blocking:
 *  - network: AdBlocker cancels requests to known ad hosts/patterns
 *  - visual:  AdScript hides leftover ad UI and auto-skips ads
 */
class PlayerActivity : Activity() {

    companion object {
        const val EXTRA_URL = "url"
        private const val FEED_PATH = "/feeds/videos.xml"
    }

    private lateinit var webView: WebView
    private lateinit var contentFrame: FrameLayout
    private lateinit var fullscreenFrame: FrameLayout
    private lateinit var progress: ProgressBar

    private val subscriptionsScript by lazy {
        assets.open("subscriptions.js").use { it.readBytes().decodeToString() }
    }

    private var customView: View? = null
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_player)

        contentFrame = findViewById(R.id.content_frame)
        fullscreenFrame = findViewById(R.id.fullscreen_frame)
        progress = findViewById(R.id.progress)
        webView = findViewById(R.id.webview)

        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)

        configureWebView()

        val url = intent.getStringExtra(EXTRA_URL) ?: "https://www.youtube.com"
        if (YouTubeUrl.extractVideoId(url) != null) {
            History(this).add(url)
        }
        webView.loadUrl(url)
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun configureWebView() {
        webView.setBackgroundColor(Color.BLACK)

        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            mediaPlaybackRequiresUserGesture = false
            mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
            useWideViewPort = true
            loadWithOverviewMode = true
            builtInZoomControls = false
            cacheMode = WebSettings.LOAD_DEFAULT
        }

        webView.webViewClient = object : WebViewClient() {

            override fun shouldInterceptRequest(
                view: WebView,
                request: WebResourceRequest
            ): WebResourceResponse? {
                return when {
                    // Serve an empty response so the ad never loads
                    AdBlocker.isAd(request) -> WebResourceResponse(
                        "text/plain",
                        "utf-8",
                        ByteArrayInputStream(ByteArray(0))
                    )
                    request.url.host == "m.youtube.com" && request.url.path == FEED_PATH ->
                        channelFeed(request.url.encodedQuery.orEmpty())
                    else -> super.shouldInterceptRequest(view, request)
                }
            }

            override fun onPageFinished(view: WebView, url: String) {
                super.onPageFinished(view, url)
                view.evaluateJavascript(AdScript.javascript, null)
                view.evaluateJavascript(subscriptionsScript, null)
            }
        }

        webView.webChromeClient = object : WebChromeClient() {

            override fun onProgressChanged(view: WebView, newProgress: Int) {
                progress.progress = newProgress
                progress.visibility = if (newProgress >= 100) View.GONE else View.VISIBLE
            }

            override fun onShowCustomView(view: View?, callback: CustomViewCallback?) {
                if (view == null) {
                    callback?.onCustomViewHidden()
                    return
                }
                if (customView != null) {
                    // Already in fullscreen; ignore the second request
                    callback?.onCustomViewHidden()
                    return
                }
                customView = view
                customViewCallback = callback
                fullscreenFrame.addView(view)
                fullscreenFrame.visibility = View.VISIBLE
                contentFrame.visibility = View.INVISIBLE
                window.addFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
                requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_SENSOR_LANDSCAPE
            }

            override fun onHideCustomView() {
                hideCustomView()
            }
        }
    }

    /**
     * The mobile site has no channel feeds, and a page there may not read them from the desktop
     * site. So the app gets them. Null, when that fails, lets the page run into the missing feed.
     * Runs on a background thread of the WebView.
     */
    private fun channelFeed(query: String): WebResourceResponse? = runCatching {
        val connection = URL("https://www.youtube.com$FEED_PATH?$query").openConnection() as HttpURLConnection
        connection.connectTimeout = 15_000
        connection.readTimeout = 15_000
        try {
            val feed = connection.inputStream.use { it.readBytes() }
            WebResourceResponse("text/xml", "utf-8", ByteArrayInputStream(feed))
        } finally {
            connection.disconnect()
        }
    }.getOrNull()

    private fun hideCustomView() {
        val view = customView ?: return
        fullscreenFrame.removeView(view)
        fullscreenFrame.visibility = View.GONE
        contentFrame.visibility = View.VISIBLE
        customView = null
        customViewCallback?.onCustomViewHidden()
        customViewCallback = null
        window.clearFlags(WindowManager.LayoutParams.FLAG_FULLSCREEN)
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
    }

    @Suppress("DEPRECATION")
    override fun onBackPressed() {
        when {
            customView != null -> hideCustomView()
            webView.canGoBack() -> webView.goBack()
            else -> super.onBackPressed()
        }
    }

    override fun onPause() {
        super.onPause()
        webView.onPause()
    }

    override fun onResume() {
        super.onResume()
        webView.onResume()
    }

    override fun onDestroy() {
        webView.destroy()
        super.onDestroy()
    }
}