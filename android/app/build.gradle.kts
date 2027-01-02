import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing. The keystore and its passwords live OUTSIDE the source tree, in
// keys/key.properties next to it; set IQRA_KEYSTORE_PROPS to point somewhere else.
// Three places, in order, and the fallback is deliberate: this box keeps the
// keystore at /tmp/keys and its properties at android/key.properties, and the
// default path below does not exist here. On 2 January that silently signed a
// release build with the debug certificate - Android would have refused it
// over the installed app, and the way out would have been an uninstall that
// takes his bookmarks, notes and khatma with it.
val keystorePropsFile = file(
    System.getenv("IQRA_KEYSTORE_PROPS")
        ?: listOf(
            "/workspace/iqra-app/keys/key.properties",
            rootProject.file("key.properties").absolutePath,
        ).firstOrNull { file(it).exists() }
        ?: "/workspace/iqra-app/keys/key.properties"
)
val keystoreProps = Properties().apply {
    if (keystorePropsFile.exists()) keystorePropsFile.inputStream().use { load(it) }
}
val hasReleaseKey = keystorePropsFile.exists() &&
    keystoreProps.getProperty("storeFile")?.let { file(it).exists() } == true

android {
    namespace = "app.iqra.iqra"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    // The release build does not run lint. It is a static check of the Android
    // sources, not part of the app: it changes nothing in the APK, and on this
    // machine it costs minutes of memory the AOT compile needs. Lint is run
    // separately when the sources change, not on every packaging.
    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // No core library desugaring: prayer notifications are implemented on
        // the platform directly (see PrayerAlarms.kt), so nothing needs it.
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "app.iqra.iqra"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // The launcher name comes from the flavour, so the comparison build can
        // sit beside the real one and be told apart at a glance.
        manifestPlaceholders["appLabel"] = "iqra"
    }

    // Two flavours, one code base.
    //
    // «prod» is the app itself: app.iqra.iqra, named iqra.
    //
    // «compare» is the build he compares against his own install: a different
    // application id, so Android treats it as another app - its own data
    // directory, its own preferences, its own notifications, and it cannot
    // replace the real one - and a name that says which is which. Same code,
    // same key, release build.
    //
    //   flutter build apk --flavor prod    --release
    //   flutter build apk --flavor compare --release
    flavorDimensions += "channel"
    productFlavors {
        create("prod") {
            dimension = "channel"
            manifestPlaceholders["appLabel"] = "iqra"
        }
        create("compare") {
            dimension = "channel"
            applicationIdSuffix = ".compare"
            versionNameSuffix = "-compare"
            manifestPlaceholders["appLabel"] = "iqra — مقارنة"
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
                enableV1Signing = true
                enableV2Signing = true
            }
        }
    }

    packaging {
        jniLibs {
            // Only arm64-v8a gets a Dart AOT snapshot (libapp.so + libflutter.so).
            // Plugin AARs also carry armeabi-v7a and x86_64 stubs; with those in
            // the APK a 32-bit phone would install and then crash at launch, so
            // they are excluded and such a device is told it is incompatible.
            excludes += listOf("lib/armeabi-v7a/**", "lib/x86_64/**", "lib/x86/**", "lib/mips/**")
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = false
            isShrinkResources = false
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


