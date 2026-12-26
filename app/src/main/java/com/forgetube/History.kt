package com.forgetube

import android.content.Context

/**
 * Tiny persistent list of recently played URLs (newest first, max 30).
 */
class History(context: Context) {

    private val prefs = context.getSharedPreferences("forgetube_history", Context.MODE_PRIVATE)

    fun all(): List<String> =
        (prefs.getString(KEY_ITEMS, "") ?: "")
            .split("\n")
            .filter { it.isNotBlank() }

    fun add(url: String) {
        val items = all().toMutableList()
        items.remove(url)
        items.add(0, url)
        while (items.size > MAX_ITEMS) items.removeAt(items.size - 1)
        prefs.edit().putString(KEY_ITEMS, items.joinToString("\n")).apply()
    }

    fun remove(url: String) {
        val items = all().toMutableList()
        items.remove(url)
        prefs.edit().putString(KEY_ITEMS, items.joinToString("\n")).apply()
    }

    fun clear() {
        prefs.edit().remove(KEY_ITEMS).apply()
    }

    companion object {
        private const val KEY_ITEMS = "items"
        private const val MAX_ITEMS = 30
    }
}