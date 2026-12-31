package com.forgetube

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.ArrayAdapter
import android.widget.Button
import android.widget.EditText
import android.widget.ListView
import android.widget.TextView
import android.widget.Toast

/**
 * Home screen: paste a YouTube link / video ID, search, or pick from history.
 */
class MainActivity : Activity() {

    private lateinit var input: EditText
    private lateinit var recentList: ListView
    private lateinit var emptyView: TextView
    private lateinit var history: History

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        history = History(this)
        input = findViewById(R.id.input)
        recentList = findViewById(R.id.recent_list)
        emptyView = findViewById(R.id.empty_view)

        findViewById<Button>(R.id.btn_play).setOnClickListener { playInput() }
        findViewById<Button>(R.id.btn_search).setOnClickListener { searchInput() }
        findViewById<Button>(R.id.btn_subscriptions).setOnClickListener { openPlayer(YouTubeUrl.SUBSCRIPTIONS) }
        findViewById<Button>(R.id.btn_clear).setOnClickListener {
            history.clear()
            refreshHistory()
        }

        handleViewIntent(intent)
        Updater(this).checkOnce()
    }

    override fun onResume() {
        super.onResume()
        refreshHistory()
    }

    /** Opens the player when Forgetube was started from a shared YouTube link. */
    private fun handleViewIntent(intent: Intent?) {
        val data: Uri = intent?.data ?: return
        val url = data.toString()
        val videoId = YouTubeUrl.extractVideoId(url)
        openPlayer(if (videoId != null) YouTubeUrl.watchUrl(videoId) else url)
    }

    private fun playInput() {
        val text = input.text.toString().trim()
        if (text.isEmpty()) {
            toast("Paste a YouTube link, video ID or search term")
            return
        }
        val videoId = YouTubeUrl.extractVideoId(text)
        val url = when {
            videoId != null -> YouTubeUrl.watchUrl(videoId)
            YouTubeUrl.looksLikeUrl(text) ->
                if (text.startsWith("http")) text else "https://$text"
            else -> YouTubeUrl.searchUrl(text)
        }
        openPlayer(url)
    }

    private fun searchInput() {
        val text = input.text.toString().trim()
        if (text.isEmpty()) {
            toast("Type something to search for")
            return
        }
        openPlayer(YouTubeUrl.searchUrl(text))
    }

    private fun openPlayer(url: String) {
        hideKeyboard()
        startActivity(
            Intent(this, PlayerActivity::class.java)
                .putExtra(PlayerActivity.EXTRA_URL, url)
        )
    }

    private fun refreshHistory() {
        val items = history.all()
        emptyView.visibility = if (items.isEmpty()) View.VISIBLE else View.GONE
        recentList.adapter = ArrayAdapter(
            this,
            android.R.layout.simple_list_item_1,
            android.R.id.text1,
            items
        )
        recentList.setOnItemClickListener { _, _, position, _ ->
            openPlayer(items[position])
        }
        recentList.setOnItemLongClickListener { _, _, position, _ ->
            history.remove(items[position])
            refreshHistory()
            true
        }
    }

    private fun hideKeyboard() {
        val imm = getSystemService(INPUT_METHOD_SERVICE) as InputMethodManager
        imm.hideSoftInputFromWindow(input.windowToken, 0)
    }

    private fun toast(message: String) {
        Toast.makeText(this, message, Toast.LENGTH_SHORT).show()
    }
}