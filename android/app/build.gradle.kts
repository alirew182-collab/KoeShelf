import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("org.jetbrains.kotlin.plugin.serialization")
}

val keystoreProperties = Properties().apply {
    val f = rootProject.file("key.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}

android {
    namespace = "app.koeshelf.koeshelf"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.koeshelf"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // Как у Mihon: ниже Android 8 сборка подменяет java.time, и расширения её не узнают.
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Источники Mihon: интерфейс, на который опираются расширения.
    sourceSets["main"].kotlin.srcDir("../../third_party/mihon_api/src")

    // «Доступ»: Android запускает программы только из папки библиотек, поэтому они должны лежать там файлами.
    packaging { jniLibs { useLegacyPackaging = true } }

    signingConfigs {
        if (keystoreProperties.isNotEmpty()) {
            create("release") {
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Без android/key.properties сборка подписывается отладочным ключом.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
            // Расширения ищут классы по именам: их нельзя ни удалить, ни переименовать.
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
        optIn.add("kotlinx.serialization.ExperimentalSerializationApi")
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Библиотеки, которыми пользуются расширения Mihon. Версии — как в Mihon 0.21.3.
    implementation("com.squareup.okhttp3:okhttp:5.5.1")
    implementation("com.squareup.okhttp3:okhttp-brotli:5.5.1")
    implementation("com.squareup.okhttp3:okhttp-zstd:5.5.1")
    implementation("com.squareup.okio:okio:3.18.2")
    implementation("io.reactivex:rxjava:1.3.8")
    implementation("org.jsoup:jsoup:1.23.2")
    implementation("uy.kohesive.injekt:injekt-core:1.16.1")
    implementation("com.github.zhanghai.quickjs-java:quickjs-android:547f5b1597")
    implementation("androidx.webkit:webkit:1.15.0")
    implementation("androidx.preference:preference-ktx:1.2.1")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.12.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json-okio:1.12.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-protobuf:1.12.0")
    implementation("cz.adaptech.tesseract4android:tesseract4android:4.9.0")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
