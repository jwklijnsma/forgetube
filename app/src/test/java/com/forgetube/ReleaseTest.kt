package com.forgetube

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ReleaseTest {

    private val base = "https://github.com/jwklijnsma/forgetube/releases"

    @Test
    fun comparesNumbersNotText() {
        assertTrue(Release.isNewer("1.0.10", "1.0.9"))
        assertTrue(Release.isNewer("2.0.0", "1.9.9"))
        assertFalse(Release.isNewer("1.0.1", "1.0.1"))
        assertFalse(Release.isNewer("1.0.1", "1.1.0"))
    }

    @Test
    fun localBuildsNeverUpdate() {
        assertFalse(Release.isNewer("9.9.9", "0.0.0"))
        assertFalse(Release.isNewer("9.9.9", "dev"))
    }

    @Test
    fun readsTheVersionOnlyFromThisRepository() {
        assertEquals("1.2.3", Release.versionFrom("$base/tag/v1.2.3"))
        assertNull(Release.versionFrom("$base/tag/v1.2.3/../x"))
        assertNull(Release.versionFrom("$base"))
        assertNull(Release.versionFrom("https://example.com/releases/tag/v1.2.3"))
    }

    @Test
    fun findsTheChecksum() {
        val sum = "ab".repeat(32)
        val sums = "${"cd".repeat(32)}  other.zip\n$sum  a.apk\nshort  b.apk\n"
        assertEquals(sum, Release.checksum(sums, "a.apk"))
        assertNull(Release.checksum(sums, "b.apk"))
        assertNull(Release.checksum(sums, "c.apk"))
    }
}
