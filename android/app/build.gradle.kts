plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.finnbudy"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // Flag to enable support for the new language APIs
        isCoreLibraryDesugaringEnabled = true
        // Target Java 21 via toolchain. Use JavaVersion.VERSION_21 if available,
        // otherwise configure via toolchain above. Keep compatibility settings
        // for tasks that read these values.
        sourceCompatibility = JavaVersion.toVersion(21)
        targetCompatibility = JavaVersion.toVersion(21)
    }

    kotlinOptions {
        // Kotlin jvmTarget expects a string like "21" for Java 21 support
        // in newer Kotlin versions. If your Kotlin plugin doesn't accept "21",
        // you can use "17" or "1.8" as a fallback until Kotlin adds explicit support.
        jvmTarget = "21"
    }

    defaultConfig {
        applicationId = "com.example.finnbudy"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // This is the dependency for core library desugaring
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
