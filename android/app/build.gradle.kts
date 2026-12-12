import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.android)
    alias(libs.plugins.kotlin.compose)
}

val releaseKey = providers.gradleProperty("releaseKey").map { path ->
    Properties().apply { file(path).inputStream().use(::load) }
}

android {
    namespace = "io.github.vocal"
    compileSdk = libs.versions.compileSdk.get().toInt()
    defaultConfig {
        applicationId = "io.github.vocal"
        minSdk = libs.versions.minSdk.get().toInt()
        targetSdk = libs.versions.targetSdk.get().toInt()
        versionCode = 1
        versionName = "0.1.0"
        ndk { abiFilters += listOf("arm64-v8a") }
    }
    if (releaseKey.isPresent) {
        val key = releaseKey.get()
        signingConfigs.create("release") {
            storeFile = file(key.getValue("storeFile"))
            storePassword = key.getValue("storePassword") as String
            keyAlias = key.getValue("keyAlias") as String
            keyPassword = key.getValue("storePassword") as String
        }
        buildTypes.getByName("release") { signingConfig = signingConfigs.getByName("release") }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.toVersion(libs.versions.jvm.get())
        targetCompatibility = JavaVersion.toVersion(libs.versions.jvm.get())
    }
    buildFeatures { compose = true }
    packaging { jniLibs { useLegacyPackaging = true } }
}

kotlin {
    compilerOptions { jvmTarget.set(JvmTarget.fromTarget(libs.versions.jvm.get())) }
}

dependencies {
    implementation(project(":core"))
    implementation(project(":ui"))
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.runtime)
    implementation(libs.activity.compose)
    implementation(libs.lifecycle.runtime)
    implementation(libs.lifecycle.viewmodel)
    implementation(libs.savedstate)
    implementation(libs.coroutines.android)
    implementation(files("libs/sherpa-onnx-2.0.1.aar"))
    testImplementation(libs.junit)
    testImplementation(libs.coroutines.test)
}
