import java.net.URI
import java.security.MessageDigest

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.group05.english_pronunciation_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications needs desugaring for scheduled notifications
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.group05.english_pronunciation_app"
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

dependencies {
    implementation("com.alphacephei:vosk-android:0.3.47")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

// Bundle the English model so a failed Azure request can be retried locally.
val modelName = "vosk-model-small-en-us-0.15.zip"
val modelArchive = gradle.gradleUserHomeDir.resolve(modelName)
val modelAssets = layout.buildDirectory.dir("generated/offlineSpeech")
val prepareOfflineSpeech by tasks.registering(Copy::class) {
    from(modelArchive)
    into(modelAssets)
    doFirst {
        check(modelArchive.isFile) { "Missing $modelName in Gradle user home" }
    }
}
val fetchSpeechModel by tasks.registering {
    outputs.file(modelArchive)
    doLast {
        if (!modelArchive.isFile) {
            val connection = URI("https://alphacephei.com/vosk/models/$modelName").toURL().openConnection()
            connection.connectTimeout = 15000
            connection.readTimeout = 60000
            val temporary = modelArchive.resolveSibling("$modelName.part")
            connection.getInputStream().use { input ->
                temporary.outputStream().use { input.copyTo(it) }
            }
            val hash = MessageDigest.getInstance("SHA-256").digest(temporary.readBytes())
                .joinToString("") { "%02x".format(it) }
            check(hash == "30f26242c4eb449f948e42cb302dd7a686cb29a3423a8367f99ff41780942498") {
                "Invalid offline speech model checksum"
            }
            check(temporary.renameTo(modelArchive))
        }
    }
}
prepareOfflineSpeech.configure { dependsOn(fetchSpeechModel) }
android.sourceSets.getByName("main").assets.srcDir(modelAssets.get().asFile)
tasks.named("preBuild") { dependsOn(prepareOfflineSpeech) }
