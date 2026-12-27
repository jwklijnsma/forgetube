plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.forgetube"
    compileSdk = 34

    defaultConfig {
        applicationId = "com.forgetube"
        minSdk = 24
        targetSdk = 34
        // The release workflow passes these with -P; a local build is 1 / 1.0
        versionCode = (project.findProperty("forgetubeVersionCode") as String?)?.toInt() ?: 1
        versionName = project.findProperty("forgetubeVersionName") as String? ?: "1.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}