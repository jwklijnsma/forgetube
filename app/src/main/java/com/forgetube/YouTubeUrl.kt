package com.forgetube

import android.net.Uri

/**
 * Helpers to recognise YouTube links and turn user input into URLs.
 */
object YouTubeUrl {

    private val ID_REGEX = Regex("^[A-Za-z0-9_-]{11}$")

    /**
     * Extracts an 11-character video id from pretty much any YouTube URL form:
     * watch?v=, youtu.be/, /shorts/, /embed/, /live/, /v/, or a bare id.
     * Returns null when the input is not a YouTube video link.
     */
    fun extractVideoId(input: String): String? {
        val trimmed = input.trim()
        if (trimmed.isEmpty()) return null
        if (ID_REGEX.matches(trimmed)) return trimmed

        val uri = runCatching {
            Uri.parse(if (trimmed.contains("://")) trimmed else "https://$trimmed")
        }.getOrNull() ?: return null

        val host = uri.host?.lowercase() ?: return null
        val path = uri.path.orEmpty()

        return when {
            host == "youtu.be" ->
                path.trimStart('/').substringBefore('?').takeIf { ID_REGEX.matches(it) }

            host.endsWith("youtube.com") || host.endsWith("youtube-nocookie.com") -> {
                uri.getQueryParameter("v")?.takeIf { ID_REGEX.matches(it) }
                    ?: run {
                        val segments = path.split("/").filter { it.isNotEmpty() }
                        val prefix = segments.indexOfFirst { it in setOf("shorts", "embed", "live", "v") }
                        if (prefix >= 0 && prefix + 1 < segments.size &&
                            ID_REGEX.matches(segments[prefix + 1])
                        ) {
                            segments[prefix + 1]
                        } else {
                            null
                        }
                    }
            }

            else -> null
        }
    }

    /** This page gets its content from web/subscriptions.js. */
    const val SUBSCRIPTIONS = "https://m.youtube.com/feed/subscriptions"

    fun watchUrl(videoId: String): String =
        "https://www.youtube.com/watch?v=$videoId&autoplay=1"

    fun searchUrl(query: String): String =
        "https://www.youtube.com/results?search_query=" + Uri.encode(query)

    /** True when the text looks like a web address rather than a search query. */
    fun looksLikeUrl(input: String): Boolean {
        val trimmed = input.trim()
        return trimmed.startsWith("http://") || trimmed.startsWith("https://") ||
            (trimmed.contains('.') && !trimmed.contains(' '))
    }
}