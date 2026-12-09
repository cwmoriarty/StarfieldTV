import java.util.Properties

plugins {
  alias(libs.plugins.android.application)
  alias(libs.plugins.compose.compiler)
}

val uploadKeyPropsFile = File(
  System.getenv("ANDROID_UPLOAD_KEY_PROPS")
    ?: "${System.getProperty("user.home")}/Documents/dev/AndroidKeys/starfieldtv-upload.properties"
)
val uploadKeyProps = Properties().apply {
  if (uploadKeyPropsFile.exists()) {
    uploadKeyPropsFile.inputStream().use(::load)
  }
}

android {
  namespace = "com.cwm.starfieldtv"
  compileSdk = 36

  defaultConfig {
    applicationId = "com.cwm.starfieldtv"
    minSdk = 26
    targetSdk = 36
    versionCode = 1
    versionName = "1.0.0"
  }

  signingConfigs {
    create("release") {
      if (uploadKeyProps.containsKey("storeFile")) {
        storeFile = File(uploadKeyProps.getProperty("storeFile"))
        storePassword = uploadKeyProps.getProperty("storePassword")
        keyAlias = uploadKeyProps.getProperty("keyAlias")
        keyPassword = uploadKeyProps.getProperty("keyPassword")
      }
    }
  }

  buildTypes {
    release {
      isMinifyEnabled = true
      isShrinkResources = true
      ndk {
        debugSymbolLevel = "SYMBOL_TABLE"
      }
      proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
      if (uploadKeyProps.containsKey("storeFile")) {
        signingConfig = signingConfigs.getByName("release")
      }
    }
  }

  compileOptions {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
  }

  buildFeatures {
    compose = true
    aidl = false
    buildConfig = false
    shaders = false
  }

  packaging {
    resources {
      excludes += "/META-INF/{AL2.0,LGPL2.1}"
    }
  }
}

kotlin {
  jvmToolchain(21)
  compilerOptions {
    jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
  }
}

dependencies {
  val composeBom = platform(libs.androidx.compose.bom)
  implementation(composeBom)

  implementation(libs.androidx.core.ktx)
  implementation(libs.androidx.lifecycle.runtime.ktx)
  implementation(libs.androidx.activity.compose)
  implementation(libs.androidx.compose.ui)
  implementation(libs.androidx.compose.ui.tooling.preview)
  implementation(libs.androidx.compose.material3)

  debugImplementation(libs.androidx.compose.ui.tooling)

  testImplementation(libs.junit)
}
