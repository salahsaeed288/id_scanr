allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
// Do not apply the Google Services plugin at the root project. It must be
// applied only in the Android application module (android/app). Applying it
// here causes: "The google-services Gradle plugin needs to be applied on a
// project with com.android.application or com.android.dynamic-feature.".
plugins {
        // no-op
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
