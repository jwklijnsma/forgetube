plugins {
    id("com.android.application")
}

android {
    namespace = "com.forgetube"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.forgetube"
        minSdk = 24
        targetSdk = 34
        // The release workflow passes these with -P; 0.0.0 is a local build, which never updates itself
        versionCode = (project.findProperty("forgetubeVersionCode") as String?)?.toInt() ?: 1
        versionName = project.findProperty("forgetubeVersionName") as String? ?: "0.0.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    // subscriptions.js, the same file in every client
    sourceSets["main"].assets.srcDir("../web")

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}
