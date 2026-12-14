allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    // Force compileSdk 37 for file_picker BEFORE it gets evaluated
    if (name == "file_picker") {
        afterEvaluate {
            if (extensions.findByName("android") != null) {
                extensions.configure<com.android.build.gradle.BaseExtension>("android") {
                    compileSdkVersion(37)
                }
            }
        }
    }
    
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}