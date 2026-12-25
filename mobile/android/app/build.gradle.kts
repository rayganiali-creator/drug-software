import java.util.Base64
import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The public review certificate must never sign connected pilot builds.
val pilot = providers.gradleProperty("dart-defines").orNull.orEmpty().split(",").any {
    String(Base64.getDecoder().decode(it)).startsWith("PILOT_ORIGIN=")
}
val reviewSigning = Properties().apply {
    val file = if (pilot) {
        val path = System.getenv("MED_SIGNING_PROPERTIES") ?: error("Private pilot signing properties required")
        File(path).also { require(it.isAbsolute && it.isFile) }
    } else rootProject.file("app/review-signing.properties")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}
val hasReviewKey = reviewSigning.getProperty("storeFile") != null

if (pilot) {
    require(hasReviewKey && File(reviewSigning.getProperty("storeFile")).isAbsolute)
    require(File(reviewSigning.getProperty("storeFile")).canonicalFile.toPath().startsWith(rootDir.parentFile.parentFile.canonicalFile.toPath()).not())
}

// Read the plugin extension by name for compatibility across Flutter Gradle plugin versions.
val flutterConfig = extensions.getByName("flutter")
fun flutterSetting(name: String): Any = flutterConfig.withGroovyBuilder { getProperty(name)!! }

android {
    namespace = "health.medsmarter.medsmarter_mobile"
    compileSdk = flutterSetting("compileSdkVersion") as Int
    ndkVersion = flutterSetting("ndkVersion") as String

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "health.medsmarter.medsmarter_mobile" + if (pilot) ".pilot" else ""
        // Flutter 3.50 supports Android 7.0 (API 24) and newer; asking for a
        // lower level is clamped by the toolchain.
        minSdk = flutterSetting("minSdkVersion") as Int
        targetSdk = flutterSetting("targetSdkVersion") as Int
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutterSetting("versionCode") as Int
        versionName = flutterSetting("versionName") as String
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

flutterConfig.withGroovyBuilder { setProperty("source", "../..") }
