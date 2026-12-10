plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.zeppbridge.pacebridge"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.zeppbridge.pacebridge"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // 产品范围是 Android 10（API 29）及以上；低于这个版本不再适配。
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val keystorePath = providers.environmentVariable("PACEWISE_ANDROID_KEYSTORE").orNull
    val keystorePassword = providers.environmentVariable("PACEWISE_ANDROID_KEYSTORE_PASSWORD").orNull
    val releaseSigning = if (keystorePath != null || keystorePassword != null) {
        require(!keystorePath.isNullOrBlank() && !keystorePassword.isNullOrBlank()) {
            "Set PACEWISE_ANDROID_KEYSTORE and PACEWISE_ANDROID_KEYSTORE_PASSWORD together."
        }
        signingConfigs.create("pacewiseRelease") {
            storeFile = file(keystorePath)
            storeType = "PKCS12"
            storePassword = keystorePassword
            keyAlias = "pacewise-release"
            keyPassword = keystorePassword
        }
    } else {
        null
    }

    buildTypes {
        release {
            signingConfig = releaseSigning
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
