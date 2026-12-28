allprojects {
    repositories {
        google()
        mavenCentral()
        // Только распознавание текста (Tesseract4Android) и JavaScript для расширений (QuickJS).
        maven("https://jitpack.io") {
            content {
                includeGroupByRegex("cz\\.adaptech.*")
                includeGroupByRegex("com\\.github\\.zhanghai.*")
            }
        }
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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
