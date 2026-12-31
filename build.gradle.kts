buildscript {
    dependencies {
        // Build tools that the Android plugin brings in, raised to versions without known
        // vulnerabilities. Nothing here ends up in the app. Dependabot can only update what is
        // named in a build file. Remove a line when the plugin itself asks for that version.
        constraints {
            classpath("com.google.guava:guava:33.8.0-jre")
            classpath("org.apache.commons:commons-lang3:3.18.0")
            classpath("org.apache.httpcomponents:httpclient:4.5.14")
            classpath("org.bitbucket.b_c:jose4j:0.9.7")
            classpath("org.bouncycastle:bcpkix-jdk18on:1.87")
            classpath("org.bouncycastle:bcprov-jdk18on:1.87")
            classpath("org.jdom:jdom2:2.0.6.1")
            classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.21")
        }
    }
}

plugins {
    id("com.android.application") version "9.5.3" apply false
}
