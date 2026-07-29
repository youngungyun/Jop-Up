import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val oauthLocalProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}

val oauthEnvProperties = Properties().apply {
    val file = rootProject.file("../../../.env")
    if (file.exists()) {
        file.inputStream().use { load(it) }
    }
}

fun oauthProperty(name: String, fallback: String): String =
    project.findProperty(name)?.toString()
        ?: oauthLocalProperties.getProperty(name)
        ?: oauthEnvProperties.getProperty(name)
        ?: System.getenv(name)
        ?: fallback

android {
    namespace = "com.example.jobup_flutter_proto"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.jobup_flutter_proto"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        manifestPlaceholders["KAKAO_NATIVE_APP_KEY"] =
            oauthProperty("KAKAO_NATIVE_APP_KEY", "not-configured")
        resValue(
            "string",
            "naver_client_id",
            oauthProperty("NAVER_CLIENT_ID", "not-configured"),
        )
        resValue(
            "string",
            "naver_client_secret",
            oauthProperty("NAVER_CLIENT_SECRET", "not-configured"),
        )
        resValue(
            "string",
            "naver_client_name",
            oauthProperty("NAVER_CLIENT_NAME", "JobUp"),
        )
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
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
