package com.forgetube

import android.webkit.WebResourceRequest

/**
 * Network-level ad blocking for the player WebView.
 *
 * YouTube (and Google in general) serves ads and ad-related telemetry from a
 * handful of well-known hosts and URL patterns. Anything matching those is
 * cancelled before it is fetched, which kills pre-roll/mid-roll ad scripts,
 * banner ads and ad beacons.
 */
object AdBlocker {

    private val blockedHosts = listOf(
        "doubleclick.net",
        "googlesyndication.com",
        "googleadservices.com",
        "adservice.google.",
        "pagead.google.com",
        "youtube-ui.com",          // ad pattern scripts
        "google-analytics.com",
        "googletagmanager.com"
    )

    private val blockedKeywords = listOf(
        "ad_break",
        "ad_pattern",
        "/pagead/",
        "/ads/",
        "doubleclick",
        "googlesyndication",
        "googleadservices",
        "get_ads",
        "youtubei/v1/ad",
        "partnerads",
        "ads-ec",
        "/pcs/activepage"
    )

    fun isAd(url: String?): Boolean {
        if (url.isNullOrBlank()) return false
        val lower = url.lowercase()
        return blockedHosts.any { lower.contains(it) } ||
            blockedKeywords.any { lower.contains(it) }
    }

    /** Convenience overload for the modern WebResourceRequest API. */
    fun isAd(request: WebResourceRequest): Boolean = isAd(request.url?.toString())
}