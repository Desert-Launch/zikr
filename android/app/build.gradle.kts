import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The values passed with --dart-define(-from-file). The flutter tool hands them
// to Gradle as one comma-separated list of base64 `KEY=value` entries.
val dartDefines: Map<String, String> =
    (project.findProperty("dart-defines") as String?)
        ?.split(",")
        ?.mapNotNull { entry ->
            val pair = String(Base64.getDecoder().decode(entry)).split("=", limit = 2)
            if (pair.size == 2) pair[0] to pair[1] else null
        }
        ?.toMap()
        ?: emptyMap()

// The upload key's credentials live in android/key.properties (gitignored,
// never committed). Machines without it keep signing release with the debug
// key, so `flutter run --release` still works there.
val keystoreProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) FileInputStream(file).use { load(it) }
}

android {
    namespace = "com.zikrmobile.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.zikrmobile.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // The Maps SDK reads its key from the manifest, so the same key the Dart
        // side uses for Places is injected there: from the define locally, from
        // the environment on Codemagic (whose pre-build script puts the key in
        // the Dart source, not in the defines). Empty without either; the
        // mosques screen then never creates a map (see MapsSdkPlugin).
        manifestPlaceholders["googleMapsApiKey"] =
            dartDefines["GOOGLE_MAPS_API_KEY"]?.takeIf { it.isNotBlank() }
                ?: System.getenv("GOOGLE_MAPS_API_KEY")
                ?: ""
    }

    signingConfigs {
        if (!keystoreProperties.isEmpty) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig =
                signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")

            // R8 runs on release builds and strips generic signatures, which
            // makes Gson blow up inside flutter_local_notifications' alarm
            // receiver ("Missing type parameter.") — the process dies and the
            // notification is never posted. proguard-rules.pro keeps what the
            // notification/alarm plugins reflect over; it is only applied when
            // minification is declared here, so both are set explicitly.
            isMinifyEnabled = true
            // Deliberately OFF: the adhan / salawat clips in res/raw are only
            // referenced by name from Dart (RawResourceAndroidNotificationSound),
            // so the resource shrinker cannot see them and would strip them.
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
