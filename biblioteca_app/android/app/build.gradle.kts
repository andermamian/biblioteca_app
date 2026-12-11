import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // El plugin de Gradle de Flutter debe aplicarse después de los plugins de Android y Kotlin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Si existe android/key.properties (ver README, "Firmar la versión de release"),
// el APK de release se firma con esa llave; si no, se usa la llave de depuración
// para que `flutter build apk --release` funcione igual.
// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: firma, llave, key.properties, si existe, llave de depuración, compila en cualquier PC.
// Decir: "Si existe key.properties el APK de release se firma con mi llave; si no, usa la de depuración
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
        // Identificador único de la aplicación (https://developer.android.com/studio/build/application-id.html). Se deja igual para poder actualizar versiones anteriores.
        // EXPONER (Fase 5) ----------------------------------------
        // Palabras clave: applicationId sin cambiar, se puede actualizar sin perder datos.
        // Decir: "Dejé el applicationId igual para que quien tenga una versión anterior actualice sin desinstalar."
        applicationId = "com.example.biblioteca_app"
        // Estos valores se pueden ajustar según las necesidades de la aplicación.
        // Más información: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Usa el código de versión de pubspec.yaml. Con APK divididos, Flutter suma
        // automáticamente 1000 * ABI_VERSION. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // Se puede forzar el valor de versionCode con la opción `-P force-version-code-ignoring-abi=true`
        // al compilar.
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
        // Palabras clave: buildTypes release, elige la firma según exista o no key.properties, modo release.
        // Decir: "El APK de release es más liviano y rápido que el de depuración y es el que se entrega al usuario."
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
