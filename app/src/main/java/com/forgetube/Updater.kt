package com.forgetube

import android.app.Activity
import android.app.AlertDialog
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.widget.Toast
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import kotlin.concurrent.thread

/**
 * Looks for a new release when the app starts, and installs it when the user agrees.
 * Android itself asks for confirmation too, and only accepts an APK signed with the same key.
 */
class Updater(private val activity: Activity) {

    /** Checks once per start of the app. Without a connection nothing happens. */
    fun checkOnce() {
        if (checked) return
        checked = true
        thread {
            val latest = runCatching { latestVersion() }.getOrNull() ?: return@thread
            val current = currentVersion()
            if (Release.isNewer(latest, current)) onScreen { offer(latest, current) }
        }
    }

    private fun offer(latest: String, current: String) {
        AlertDialog.Builder(activity)
            .setTitle(activity.getString(R.string.update_title, latest))
            .setMessage(activity.getString(R.string.update_message, current))
            .setPositiveButton(R.string.update_now) { _, _ -> update(latest) }
            .setNegativeButton(R.string.update_later, null)
            .show()
    }

    private fun update(version: String) {
        val busy = AlertDialog.Builder(activity)
            .setMessage(R.string.update_downloading)
            .setCancelable(false)
            .show()
        thread {
            val error = runCatching {
                val apk = download(version)
                try {
                    if (!sameKey(apk)) throw IOException(activity.getString(R.string.update_other_key))
                    install(apk)
                } finally {
                    apk.delete()
                }
            }.exceptionOrNull()
            onScreen {
                busy.dismiss()
                if (error != null) failed(error)
            }
        }
    }

    private fun failed(error: Throwable) {
        AlertDialog.Builder(activity)
            .setTitle(R.string.update_failed)
            .setMessage(error.message)
            .setPositiveButton(R.string.update_open_page) { _, _ ->
                try {
                    activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(Release.LATEST)))
                } catch (_: ActivityNotFoundException) {
                    Toast.makeText(activity, Release.LATEST, Toast.LENGTH_LONG).show()
                }
            }
            .setNegativeButton(android.R.string.cancel, null)
            .show()
    }

    private fun latestVersion(): String? {
        val connection = open(Release.LATEST)
        try {
            connection.requestMethod = "HEAD"
            connection.responseCode     // follows the redirect
            return Release.versionFrom(connection.url.toString())
        } finally {
            connection.disconnect()
        }
    }

    private fun download(version: String): File {
        val name = Release.fileName(version)
        val sums = open(Release.download(version, "SHA256SUMS.txt")).inputStream.use { it.readBytes().decodeToString() }
        val expected = Release.checksum(sums, name) ?: throw IOException("No checksum for $name")

        val apk = File(activity.cacheDir, "update.apk")
        val digest = MessageDigest.getInstance("SHA-256")
        open(Release.download(version, name)).inputStream.use { input ->
            apk.outputStream().use { output ->
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val count = input.read(buffer)
                    if (count < 0) break
                    digest.update(buffer, 0, count)
                    output.write(buffer, 0, count)
                }
            }
        }
        if (digest.digest().joinToString("") { "%02x".format(it) } != expected) {
            apk.delete()
            throw IOException("The download is damaged")
        }
        return apk
    }

    private fun install(apk: File) {
        val installer = activity.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(PackageInstaller.SessionParams.MODE_FULL_INSTALL)
        params.setAppPackageName(activity.packageName)
        installer.openSession(installer.createSession(params)).use { session ->
            session.openWrite("forgetube", 0, apk.length()).use { output ->
                apk.inputStream().use { it.copyTo(output) }
                session.fsync(output)
            }
            // The installer adds its answer to this intent, so it has to be mutable.
            val mutable = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            val answer = PendingIntent.getBroadcast(
                activity, 0, Intent(activity, UpdateReceiver::class.java),
                PendingIntent.FLAG_UPDATE_CURRENT or mutable
            )
            session.commit(answer.intentSender)
        }
    }

    @Suppress("DEPRECATION")
    private fun sameKey(apk: File): Boolean {
        fun keys(info: PackageInfo?) = info?.signatures?.toSet().orEmpty()
        val flags = PackageManager.GET_SIGNATURES
        val packages = activity.packageManager
        val new = packages.getPackageArchiveInfo(apk.path, flags)
        val installed = keys(packages.getPackageInfo(activity.packageName, flags))
        return new?.packageName == activity.packageName && installed.isNotEmpty() && keys(new) == installed
    }

    private fun currentVersion(): String =
        activity.packageManager.getPackageInfo(activity.packageName, 0).versionName.orEmpty()

    private fun open(address: String): HttpURLConnection =
        (URL(address).openConnection() as HttpURLConnection).apply {
            connectTimeout = 15_000
            readTimeout = 30_000
        }

    private fun onScreen(action: () -> Unit) = activity.runOnUiThread {
        if (!activity.isFinishing && !activity.isDestroyed) action()
    }

    private companion object {
        var checked = false
    }
}

/** Gets the answer of Android's package installer. Not exported: only this app's own request reaches it. */
class UpdateReceiver : BroadcastReceiver() {

    @Suppress("DEPRECATION")
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.getIntExtra(PackageInstaller.EXTRA_STATUS, PackageInstaller.STATUS_FAILURE)) {
            PackageInstaller.STATUS_PENDING_USER_ACTION ->
                intent.getParcelableExtra<Intent>(Intent.EXTRA_INTENT)?.let {
                    context.startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }
            PackageInstaller.STATUS_SUCCESS, PackageInstaller.STATUS_FAILURE_ABORTED -> Unit
            else -> Toast.makeText(
                context,
                intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE) ?: context.getString(R.string.update_failed),
                Toast.LENGTH_LONG
            ).show()
        }
    }
}
