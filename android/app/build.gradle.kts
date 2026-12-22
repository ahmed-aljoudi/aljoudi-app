import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// توقيع نسخة النشر (Release signing)
// الملف android/key.properties ما ينرفع ويا الكود (مكتوب بالـ .gitignore).
// شوف key.properties.example ودليل النشر حتى تسويه.
// إذا الملف مو موجود، نسخة الـ release تتوقع بمفتاح التجربة (debug) بس للتجربة.
// ---------------------------------------------------------------------------
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    // صفحات المصحف المطبوع (حزمة عند الطلب، ما تنزل ويا التطبيق)
    assetPacks += listOf(":mushaf_pages")
    namespace = "com.aljoodi.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // مطلوب لمكتبة الإشعارات (flutter_local_notifications)
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // معرّف التطبيق بالمتجر. لا تغيّره بعد أول نشر.
        applicationId = "com.aljoodi.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // رقم النسخة يجي من pubspec.yaml (version: 1.0.0+1)
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    // فحص lint وقت بناء النشر نطفيه: أداة الفحص نفسها تنهار على مكتبة اختيار الصور
    // (image_picker) وتوقف البناء، وهذا خلل بالأداة مو بكودنا. فحص الكود يصير قبل بخطوة flutter analyze.
    // مكتبات x86 (32 بت) ما إلها فايدة: Flutter نفسه ما يشتغل عليها، ومكتبة ONNX
    // (صحّح تجويدي) لوحدها تزيد ٣٥ ميغا بيها. نشيلها حتى يصغر الملف.
    packaging {
        jniLibs {
            excludes += "lib/x86/**"
        }
    }

    lint {
        checkReleaseBuilds = false
        abortOnError = false
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.google.android.play:asset-delivery:2.3.0")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
