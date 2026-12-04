import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// A committed review key, so every build has the same signature and new APKs
// upgrade the installed one instead of being rejected by Android.
val reviewSigning = Properties().apply {
    val file = rootProject.file("app/review-signing.properties")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}
val hasReviewKey = reviewSigning.getProperty("storeFile") != null

android {
    namespace = "health.medsmarter.medsmarter_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "health.medsmarter.medsmarter_mobile"
        // Flutter 3.50 supports Android 7.0 (API 24) and newer; asking for a
        // lower level is clamped by the toolchain.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    if (hasReviewKey) {
        signingConfigs {
            create("review") {
                storeFile = file(reviewSigning.getProperty("storeFile"))
                storePassword = reviewSigning.getProperty("storePassword")
                keyAlias = reviewSigning.getProperty("keyAlias")
                keyPassword = reviewSigning.getProperty("keyPassword")
                storeType = "PKCS12"
            }
        }
    }

    buildTypes {
        getByName("debug") {
            if (hasReviewKey) {
                signingConfig = signingConfigs.getByName("review")
            }
        }
        getByName("release") {
            if (hasReviewKey) {
                signingConfig = signingConfigs.getByName("review")
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
