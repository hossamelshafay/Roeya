import java.util.Properties
import java.util.Base64
import java.net.URI

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeys = Properties()
val releaseKeysFile = rootProject.file("key.properties")
if (releaseKeysFile.isFile) {
    releaseKeysFile.inputStream().use { releaseKeys.load(it) }
}
val requiredReleaseKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasReleaseKeys = requiredReleaseKeys.all { !releaseKeys.getProperty(it).isNullOrBlank() }
if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) } && !hasReleaseKeys) {
    throw GradleException("Release signing requires android/key.properties and an authorized keystore. Debug signing is forbidden for release builds.")
}

android {
    namespace = "com.example.roeya"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.roeya"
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
        if (hasReleaseKeys) {
            create("production") {
                storeFile = rootProject.file(releaseKeys.getProperty("storeFile"))
                storePassword = releaseKeys.getProperty("storePassword")
                keyAlias = releaseKeys.getProperty("keyAlias")
                keyPassword = releaseKeys.getProperty("keyPassword")
            }
        }
    }
    buildTypes {
        release {
            if (hasReleaseKeys) signingConfig = signingConfigs.getByName("production")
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

// Each development variant derives its HTTP exception from the same define as Dart.
// Generated resources belong only to Debug/Profile, never the main or Release set.
val dartDefines = providers.gradleProperty("dart-defines").orElse("")
for (variant in listOf("debug", "profile")) {
    val resourceDir = layout.buildDirectory.dir("generated/roeyaNetwork/$variant/res")
    val generatePolicy = tasks.register("generate${variant.replaceFirstChar { it.uppercase() }}NetworkPolicy") {
        inputs.property("dart-defines", dartDefines)
        outputs.dir(resourceDir)
        doLast {
            val configured = dartDefines.get().split(',').filter { it.isNotEmpty() }
                .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
                .lastOrNull { it.startsWith("ROEYA_API_BASE_URL=") }
                ?.substringAfter('=')
            val uri = configured?.let { URI(it) }
            if (uri != null && (uri.scheme !in listOf("http", "https") ||
                        uri.host.isNullOrEmpty() || uri.rawUserInfo != null)) {
                throw GradleException("ROEYA_API_BASE_URL must be an HTTP(S) origin without credentials.")
            }
            val hosts = if (uri == null) listOf("10.0.2.2", "127.0.0.1", "192.168.1.9")
                else if (uri.scheme == "http") listOf(uri.host) else emptyList()
            val domains = hosts.joinToString("\n") { "<domain includeSubdomains=\"false\">$it</domain>" }
            val exception = if (hosts.isEmpty()) "" else
                "<domain-config cleartextTrafficPermitted=\"true\">$domains</domain-config>"
            val output = resourceDir.get().file("xml/development_network_security.xml").asFile
            output.parentFile.mkdirs()
            output.writeText("""<?xml version="1.0" encoding="utf-8"?>
<network-security-config>
    <base-config cleartextTrafficPermitted="false" />
    $exception
</network-security-config>
""")
        }
    }
    android.sourceSets.getByName(variant).res.srcDir(resourceDir.get().asFile)
    tasks.matching { it.name == "pre${variant.replaceFirstChar { it.uppercase() }}Build" }
        .configureEach { dependsOn(generatePolicy) }
}
