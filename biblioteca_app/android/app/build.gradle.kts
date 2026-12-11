import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Si existe android/key.properties (ver README, "Firmar la version de release"),
// el APK de release se firma con esa llave; si no, se usa la llave de depuracion
// para que `flutter build apk --release` funcione igual.
// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: firma, llave, key.properties, si existe, llave de depuracion, compila en cualquier PC.
// Decir: "Si existe key.properties el APK de release se firma con mi llave; si no, usa la de depuracion
// y el proyecto compila en cualquier computador. La llave real no se sube a GitHub."
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.example.biblioteca_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        // EXPONER (Fase 5) ----------------------------------------
        // Palabras clave: applicationId sin cambiar, se puede actualizar sin perder datos.
        // Decir: "Deje el applicationId igual para que quien tenga una version anterior actualice sin desinstalar."
        applicationId = "com.example.biblioteca_app"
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
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        // EXPONER (Fase 5) ----------------------------------------
        // Palabras clave: buildTypes release, elige la firma segun exista o no key.properties, modo release.
        // Decir: "El APK de release es mas liviano y rapido que el de depuracion y es el que se entrega al usuario."
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
