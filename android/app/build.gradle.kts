import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val requiredSigningKeys = listOf("storePassword", "keyPassword", "keyAlias", "storeFile")

val releaseSigningError: String? = if (!keystorePropertiesFile.isFile) {
    "Release signing is not configured: missing android/key.properties. " +
        "Create android/key.properties with storePassword, keyPassword, keyAlias, and storeFile. " +
        "Release builds never fall back to the debug key."
} else {
    FileInputStream(keystorePropertiesFile).use { stream ->
        keystoreProperties.load(stream)
    }
    val missingKeys = requiredSigningKeys.filter { key ->
        keystoreProperties.getProperty(key).isNullOrBlank()
    }
    if (missingKeys.isNotEmpty()) {
        "Release signing is incomplete in android/key.properties: missing or blank " +
            "${missingKeys.joinToString(", ")}. " +
            "Release builds never fall back to the debug key."
    } else {
        val resolvedStoreFile = rootProject.file(keystoreProperties.getProperty("storeFile").trim())
        if (!resolvedStoreFile.isFile) {
            "Release signing keystore referenced by storeFile in android/key.properties was not found. " +
                "Verify the storeFile path in android/key.properties."
        } else {
            null
        }
    }
}

android {
    namespace = "dev.deep.koshya"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "dev.deep.koshya"
        manifestPlaceholders["appLabel"] = "Koshya"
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
    }

    signingConfigs {
        if (releaseSigningError == null) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias").trim()
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile").trim())
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        getByName("debug") {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "Koshya Dev"
        }
        getByName("profile") {
            applicationIdSuffix = ".debug"
            manifestPlaceholders["appLabel"] = "Koshya Dev"
        }
        getByName("release") {
            manifestPlaceholders["appLabel"] = "Koshya"
            if (releaseSigningError == null) {
                signingConfig = signingConfigs.getByName("release")
            }
            // Never fall back to the debug signing config.
        }
    }
}

if (releaseSigningError != null) {
    gradle.taskGraph.whenReady {
        val requestsReleaseArtifact = allTasks.any { task ->
            task.project == project &&
                task.name.contains("Release") &&
                (task.name.startsWith("assemble") ||
                    task.name.startsWith("bundle") ||
                    task.name.startsWith("package") ||
                    task.name.startsWith("sign") ||
                    task.name.startsWith("validateSigning") ||
                    task.name.startsWith("install") ||
                    task.name.startsWith("publish"))
        }
        if (requestsReleaseArtifact) {
            throw GradleException(releaseSigningError)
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
