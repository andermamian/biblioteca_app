allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

// EXPONER (Fase 5) ----------------------------------------
// Palabras clave: lintVital, NoSuchMethodError, plugin image_picker_android, error de la herramienta, no afecta el APK.
// Decir: "Desactive lintVital porque fallaba por un error interno del plugin, no de mi codigo;
// sigo revisando mi codigo con flutter analyze y flutter test."
// El lint "vital" de la compilacion release falla por un error de la propia herramienta
// (NoSuchMethodError en el plugin image_picker_android). No afecta al APK, asi que se desactiva.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
