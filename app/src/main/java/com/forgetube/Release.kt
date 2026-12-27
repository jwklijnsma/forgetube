package com.forgetube

/** Where releases live, and the version and checksum rules. No Android code, so it can be unit tested. */
object Release {

    private const val REPOSITORY = "https://github.com/jwklijnsma/forgetube"

    /** GitHub redirects this to /releases/tag/vX.Y.Z of the newest release. */
    const val LATEST = "$REPOSITORY/releases/latest"

    private val VERSION = Regex("""(\d{1,5})\.(\d{1,5})\.(\d{1,5})""")

    fun fileName(version: String) = "Forgetube-v$version-android.apk"

    fun download(version: String, file: String) = "$REPOSITORY/releases/download/v$version/$file"

    /** The version in the address that [LATEST] redirects to, or null. */
    fun versionFrom(address: String): String? =
        address.substringAfter("$REPOSITORY/releases/tag/v", "").takeIf { VERSION.matches(it) }

    /** False for local builds (0.0.0) and anything that isn't a plain X.Y.Z version. */
    fun isNewer(latest: String, current: String): Boolean {
        val new = parse(latest) ?: return false
        val old = parse(current) ?: return false
        if (old.all { it == 0 }) return false
        for (i in 0..2) if (new[i] != old[i]) return new[i] > old[i]
        return false
    }

    /** The SHA-256 of [file] in the text of SHA256SUMS.txt, or null. */
    fun checksum(sums: String, file: String): String? =
        sums.lineSequence()
            .map { it.trim().split(Regex("""\s+\*?"""), limit = 2) }
            .firstOrNull { it.size == 2 && it[1] == file }
            ?.get(0)?.lowercase()?.takeIf { Regex("[0-9a-f]{64}").matches(it) }

    private fun parse(version: String): List<Int>? =
        VERSION.matchEntire(version)?.groupValues?.drop(1)?.map { it.toInt() }
}
