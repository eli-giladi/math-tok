plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "il.mathtok.mathtok"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "29.0.14206865"


    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "il.mathtok.studyfeed"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseKey = System.getenv("MATHTOK_KEYSTORE")
    signingConfigs {
        if (!releaseKey.isNullOrEmpty()) {
            create("distribution") {
                storeFile = file(releaseKey)
                storePassword = System.getenv("MATHTOK_KEY_PASS")
                keyAlias = "mathtok"
                keyPassword = System.getenv("MATHTOK_KEY_PASS")
            }
        }
    }
    buildTypes {
        release {
            if (!releaseKey.isNullOrEmpty()) {
                signingConfig = signingConfigs.getByName("distribution")
            }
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
